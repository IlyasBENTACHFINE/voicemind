import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/transcription_models.dart';

enum ModelErrorKind {
  /// No connection or the server did not answer.
  network,

  /// The device ran out of space while writing the model (ENOSPC).
  insufficientStorage,

  /// Size or SHA-256 did not match the published file.
  integrity,

  /// The user cancelled. The partial file is kept so the download resumes.
  cancelled,
  unknown,
}

class ModelStoreException implements Exception {
  const ModelStoreException(this.kind, [this.message = '']);
  final ModelErrorKind kind;
  final String message;
  @override
  String toString() => 'ModelStoreException($kind: $message)';
}

/// Where a model comes from and what it must hash to. Production uses the
/// values in [WhisperModelSpec]; tests inject small fixtures.
class ModelSource {
  const ModelSource(this.uri, this.sizeBytes, this.sha256);
  ModelSource.of(WhisperModelSpec m)
    : this(m.downloadUri, m.sizeBytes, m.sha256);
  final Uri uri;
  final int sizeBytes;
  final String sha256;
}

class DownloadProgress {
  const DownloadProgress(this.received, this.total);
  final int received;
  final int total;
  double get fraction => total <= 0 ? 0 : (received / total).clamp(0, 1);
}

/// Stores Whisper models under `<app support>/models/whisper/`.
///
/// A model counts as installed only when the file has the published size
/// and a sidecar `<file>.sha256` records the verified hash. Downloads
/// stream into `<file>.part` and resume with an HTTP Range request after an
/// interruption; the file is renamed into place only after the SHA-256
/// check passes, so a half-written or corrupted file is never loaded.
class ModelStore {
  ModelStore({
    required this._baseDir,
    Dio? dio,
    MethodChannel? platformFiles,
    ModelSource Function(WhisperModelSpec)? source,
  }) : _source = source ?? ModelSource.of,
       _dio = dio ?? Dio(),
       _files = platformFiles ?? const MethodChannel('voicemind/files');

  final Future<Directory> Function() _baseDir;
  final Dio _dio;
  final MethodChannel _files;
  final ModelSource Function(WhisperModelSpec) _source;

  /// ENOSPC on Linux/Android (28) and on Darwin (28).
  static const _enospc = 28;

  /// Expected size of [m] in bytes.
  int sizeOf(WhisperModelSpec m) => _source(m).sizeBytes;

  Future<Directory> dir() async {
    final d = Directory(p.join((await _baseDir()).path, 'models', 'whisper'));
    if (!await d.exists()) {
      await d.create(recursive: true);
      await _excludeFromBackup(d.path);
    }
    return d;
  }

  Future<File> fileFor(WhisperModelSpec m) async =>
      File(p.join((await dir()).path, m.fileName));

  Future<File> _partFor(WhisperModelSpec m) async =>
      File('${(await fileFor(m)).path}.part');

  Future<File> _hashFor(WhisperModelSpec m) async =>
      File('${(await fileFor(m)).path}.sha256');

  /// Fast check used before every transcription: size + verified-hash
  /// marker. A full re-hash is available through [verify].
  Future<bool> isInstalled(WhisperModelSpec m) async {
    final f = await fileFor(m);
    final h = await _hashFor(m);
    if (!await f.exists() || !await h.exists()) return false;
    if (await f.length() != _source(m).sizeBytes) return false;
    return (await h.readAsString()).trim() == _source(m).sha256;
  }

  /// Bytes already downloaded for an interrupted download (0 if none).
  Future<int> partialBytes(WhisperModelSpec m) async {
    final part = await _partFor(m);
    return await part.exists() ? await part.length() : 0;
  }

  Future<int> installedBytes() async {
    var total = 0;
    final d = await dir();
    await for (final e in d.list()) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  /// Downloads [m], resuming a previous partial download when possible.
  /// Emits progress; completes after the file is verified and in place.
  Stream<DownloadProgress> download(WhisperModelSpec m, {CancelToken? cancel}) {
    final controller = StreamController<DownloadProgress>();
    unawaited(() async {
      try {
        await _download(m, cancel, controller.add);
      } catch (e, st) {
        controller.addError(_map(e), st);
      } finally {
        await controller.close();
      }
    }());
    return controller.stream;
  }

  Future<void> _download(
    WhisperModelSpec m,
    CancelToken? cancel,
    void Function(DownloadProgress) onProgress,
  ) async {
    if (await isInstalled(m)) {
      onProgress(DownloadProgress(_source(m).sizeBytes, _source(m).sizeBytes));
      return;
    }
    final part = await _partFor(m);
    var have = await part.exists() ? await part.length() : 0;
    if (have > _source(m).sizeBytes) {
      await part.delete();
      have = 0;
    }
    if (have < _source(m).sizeBytes) {
      final res = await _dio.get<ResponseBody>(
        _source(m).uri.toString(),
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: true,
          headers: {if (have > 0) HttpHeaders.rangeHeader: 'bytes=$have-'},
          validateStatus: (s) => s == 200 || s == 206,
        ),
      );
      // 200 = server ignored the range: start over.
      final append = res.statusCode == 206 && have > 0;
      if (!append) have = 0;
      final sink = part.openWrite(
        mode: append ? FileMode.writeOnlyAppend : FileMode.writeOnly,
      );
      var received = have;
      var lastEmit = 0;
      try {
        await for (final chunk in res.data!.stream) {
          sink.add(chunk);
          received += chunk.length;
          // Throttle UI updates to ~1 per 256 KB.
          if (received - lastEmit >= 262144 ||
              received == _source(m).sizeBytes) {
            lastEmit = received;
            onProgress(DownloadProgress(received, _source(m).sizeBytes));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    }
    onProgress(DownloadProgress(_source(m).sizeBytes, _source(m).sizeBytes));
    await _verifyAndInstall(m, part);
  }

  Future<void> _verifyAndInstall(WhisperModelSpec m, File part) async {
    final size = await part.length();
    if (size != _source(m).sizeBytes) {
      await part.delete();
      throw ModelStoreException(
        ModelErrorKind.integrity,
        'size $size != ${_source(m).sizeBytes}',
      );
    }
    final digest = await hashFile(part.path);
    if (digest != _source(m).sha256) {
      await part.delete();
      throw const ModelStoreException(ModelErrorKind.integrity, 'sha256');
    }
    final target = await fileFor(m);
    if (await target.exists()) await target.delete();
    await part.rename(target.path);
    await (await _hashFor(m)).writeAsString(digest, flush: true);
    await _excludeFromBackup(target.path);
  }

  /// Installs a model file obtained another way (copied from a computer,
  /// a managed-device deployment, tests). It goes through the same size
  /// and SHA-256 check as a download, so a wrong file is rejected.
  Future<void> importFile(WhisperModelSpec m, File source) async {
    final part = await _partFor(m);
    await source.copy(part.path);
    await _verifyAndInstall(m, part);
  }

  /// Re-hashes an installed model. Removes it if it no longer matches.
  Future<bool> verify(WhisperModelSpec m) async {
    final f = await fileFor(m);
    if (!await f.exists()) return false;
    final ok =
        await f.length() == _source(m).sizeBytes &&
        await hashFile(f.path) == _source(m).sha256;
    if (!ok) await delete(m);
    return ok;
  }

  /// Deletes the model, its hash marker and any partial download.
  Future<void> delete(WhisperModelSpec m) async {
    for (final f in [await fileFor(m), await _partFor(m), await _hashFor(m)]) {
      if (await f.exists()) await f.delete();
    }
  }

  /// SHA-256 of a file, computed in a background isolate so hashing 150 MB
  /// never blocks the UI thread.
  static Future<String> hashFile(String path) => Isolate.run(() async {
    final d = await sha256.bind(File(path).openRead()).first;
    return d.toString();
  });

  Future<void> _excludeFromBackup(String path) async {
    if (!Platform.isIOS) return; // Android: allowBackup=false in manifest.
    try {
      await _files.invokeMethod<void>('excludeFromBackup', {'path': path});
    } on MissingPluginException {
      // Older native shell; the model is still usable.
    } on PlatformException {
      // Not fatal: the model stays usable, it is only not excluded.
    }
  }

  @visibleForTesting
  static ModelStoreException mapError(Object e) => _map(e);

  static ModelStoreException _map(Object e) {
    if (e is ModelStoreException) return e;
    if (e is DioException) {
      if (CancelToken.isCancel(e)) {
        return const ModelStoreException(ModelErrorKind.cancelled);
      }
      final inner = e.error;
      if (inner is FileSystemException) return _map(inner);
      return ModelStoreException(ModelErrorKind.network, e.type.name);
    }
    if (e is FileSystemException) {
      return e.osError?.errorCode == _enospc
          ? const ModelStoreException(ModelErrorKind.insufficientStorage)
          : ModelStoreException(ModelErrorKind.unknown, e.message);
    }
    if (e is SocketException || e is HttpException) {
      return ModelStoreException(ModelErrorKind.network, e.toString());
    }
    return ModelStoreException(ModelErrorKind.unknown, e.toString());
  }
}
