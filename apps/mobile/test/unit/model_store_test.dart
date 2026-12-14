import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicemind/features/transcription/data/model_store.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

import '../helpers/stt_fakes.dart';

/// Local HTTP server standing in for Hugging Face. Behaviour per request is
/// configurable: honour Range, cut the connection mid-file, corrupt bytes.
class FakeModelServer {
  late HttpServer server;
  final requests = <String?>[]; // Range header of each request
  bool honourRange = true;
  int? cutAfterBytes; // close the socket after this many bytes (once)
  bool corrupt = false;
  Duration chunkDelay = Duration.zero;

  Uri get base => Uri.parse('http://127.0.0.1:${server.port}');

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final name = req.uri.pathSegments.last;
      final m = WhisperModelSpec.values.firstWhere((m) => m.fileName == name);
      var bytes = fakeModelBytes[m]!;
      if (corrupt) bytes = Uint8List.fromList(bytes)..[10] ^= 0xff;
      final range = req.headers.value(HttpHeaders.rangeHeader);
      requests.add(range);
      var start = 0;
      if (range != null && honourRange) {
        start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)![1]!);
        req.response.statusCode = HttpStatus.partialContent;
        req.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${bytes.length - 1}/${bytes.length}',
        );
      }
      final body = bytes.sublist(start);
      req.response.contentLength = body.length;
      final cut = cutAfterBytes;
      if (cut != null) {
        cutAfterBytes = null;
        // Headers announce the full length, then the connection drops.
        final socket = await req.response.detachSocket();
        socket.add(body.sublist(0, cut));
        await socket.flush();
        socket.destroy();
        return;
      }
      for (var i = 0; i < body.length; i += 16384) {
        if (chunkDelay > Duration.zero) await Future<void>.delayed(chunkDelay);
        req.response.add(body.sublist(i, (i + 16384).clamp(0, body.length)));
      }
      await req.response.close();
    });
  }

  Future<void> stop() => server.close(force: true);
}

void main() {
  late Directory dir;
  late FakeModelServer srv;
  late ModelStore store;
  const m = WhisperModelSpec.tiny;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('models');
    srv = FakeModelServer();
    await srv.start();
    store = await fakeStore(dir, base: srv.base);
  });
  tearDown(() async {
    await srv.stop();
    dir.deleteSync(recursive: true);
  });

  test('fresh download reports progress, verifies and installs', () async {
    expect(await store.isInstalled(m), isFalse);
    final progress = await store.download(m).toList();
    expect(progress, isNotEmpty);
    expect(progress.last.fraction, 1);
    expect(
      progress.map((p) => p.received).toList(),
      orderedEquals([...progress.map((p) => p.received)]..sort()),
    );
    expect(await store.isInstalled(m), isTrue);
    expect(await store.partialBytes(m), 0);
    expect((await store.fileFor(m)).lengthSync(), fakeModelBytes[m]!.length);
    expect(await store.verify(m), isTrue);
  });

  test(
    'interrupted download keeps the partial file and resumes with Range',
    () async {
      srv.cutAfterBytes = 100000;
      await expectLater(
        store.download(m).drain<void>(),
        throwsA(
          isA<ModelStoreException>().having(
            (e) => e.kind,
            'kind',
            ModelErrorKind.network,
          ),
        ),
      );
      expect(await store.isInstalled(m), isFalse);
      final part = await store.partialBytes(m);
      expect(part, greaterThan(0));

      await store.download(m).drain<void>();
      expect(srv.requests.last, 'bytes=$part-');
      expect(await store.isInstalled(m), isTrue);
      expect(await store.verify(m), isTrue);
    },
  );

  test(
    'server ignoring Range (200) restarts from zero instead of appending',
    () async {
      srv.cutAfterBytes = 50000;
      await store.download(m).drain<void>().catchError((_) {});
      srv.honourRange = false;
      await store.download(m).drain<void>();
      expect(await store.isInstalled(m), isTrue);
      expect(await store.verify(m), isTrue);
    },
  );

  test(
    'corrupted download fails integrity and leaves nothing behind',
    () async {
      srv.corrupt = true;
      await expectLater(
        store.download(m).drain<void>(),
        throwsA(
          isA<ModelStoreException>().having(
            (e) => e.kind,
            'kind',
            ModelErrorKind.integrity,
          ),
        ),
      );
      expect(await store.isInstalled(m), isFalse);
      expect(await store.partialBytes(m), 0);
      expect((await store.fileFor(m)).existsSync(), isFalse);
    },
  );

  test('cancel stops the download and keeps the partial for resume', () async {
    srv.chunkDelay = const Duration(milliseconds: 20);
    final token = CancelToken();
    final f = store.download(m, cancel: token).drain<void>();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    token.cancel();
    await expectLater(
      f,
      throwsA(
        isA<ModelStoreException>().having(
          (e) => e.kind,
          'kind',
          ModelErrorKind.cancelled,
        ),
      ),
    );
    expect(await store.isInstalled(m), isFalse);
  });

  test('a tampered installed file is detected by verify and removed', () async {
    await store.download(m).drain<void>();
    final f = await store.fileFor(m);
    final bytes = f.readAsBytesSync()..[5] ^= 0x01;
    f.writeAsBytesSync(bytes);
    expect(await store.isInstalled(m), isTrue); // fast check: size+marker
    expect(await store.verify(m), isFalse); // full hash catches it
    expect(await store.isInstalled(m), isFalse);
  });

  test('wrong-size file is never reported as installed', () async {
    await store.download(m).drain<void>();
    (await store.fileFor(m)).writeAsBytesSync([1, 2, 3]);
    expect(await store.isInstalled(m), isFalse);
  });

  test(
    'delete removes model, marker and partial; storage is counted',
    () async {
      await store.download(m).drain<void>();
      expect(
        await store.installedBytes(),
        greaterThan(fakeModelBytes[m]!.length),
      );
      await store.delete(m);
      expect(await store.isInstalled(m), isFalse);
      expect(await store.installedBytes(), 0);
    },
  );

  test('importFile rejects a file that is not the published model', () async {
    final wrong = File('${dir.path}/wrong.bin')..writeAsBytesSync([1, 2, 3]);
    await expectLater(
      store.importFile(m, wrong),
      throwsA(isA<ModelStoreException>()),
    );
    expect(await store.isInstalled(m), isFalse);
  });

  test('network failure (nothing listening) maps to network', () async {
    final offline = await fakeStore(dir, base: Uri.parse('http://127.0.0.1:1'));
    await expectLater(
      offline.download(WhisperModelSpec.base).drain<void>(),
      throwsA(
        isA<ModelStoreException>().having(
          (e) => e.kind,
          'kind',
          ModelErrorKind.network,
        ),
      ),
    );
  });

  test('ENOSPC maps to insufficientStorage', () {
    const e = FileSystemException('write', '/x', OSError('No space', 28));
    expect(ModelStore.mapError(e).kind, ModelErrorKind.insufficientStorage);
    expect(
      ModelStore.mapError(
        DioException(requestOptions: RequestOptions(), error: e),
      ).kind,
      ModelErrorKind.insufficientStorage,
    );
    const other = FileSystemException('write', '/x', OSError('EIO', 5));
    expect(ModelStore.mapError(other).kind, ModelErrorKind.unknown);
  });

  test('production catalog points at the official whisper.cpp files', () {
    for (final m in WhisperModelSpec.values) {
      expect(
        m.downloadUri.toString(),
        'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/'
        'ggml-${m.id}.bin',
      );
      expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    expect(WhisperModelSpec.tiny.sizeBytes, 77691713);
    expect(WhisperModelSpec.base.sizeBytes, 147951465);
  });
}
