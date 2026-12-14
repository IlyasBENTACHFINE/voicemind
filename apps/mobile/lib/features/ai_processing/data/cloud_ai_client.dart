import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/failures.dart';
import '../../../core/providers.dart';
import '../../authentication/data/auth_repository.dart';
import '../domain/extraction_models.dart';

class TranscriptionResponse {
  const TranscriptionResponse(this.transcript, this.language);
  final String transcript;
  final String? language;
}

/// Client for the VoiceMind Edge Functions. The mobile app never talks to
/// the AI provider directly and never holds provider keys.
abstract class CloudAiClient {
  bool get isAvailable;

  Future<TranscriptionResponse> transcribe({
    required String idempotencyKey,
    required String audioPath,
    required int durationMs,
    required String timezone,
    required bool retainAudio,
    String? languageHint,
    void Function(double progress)? onUploadProgress,
  });

  Future<ExtractionResult> extract({
    required String idempotencyKey,
    required String text,
    required String timezone,
    required DateTime recordedAt,
    required String locale,
  });
}

final cloudAiClientProvider = Provider<CloudAiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasBackend) return const UnavailableCloudAiClient();
  return DioCloudAiClient(
    config: config,
    accessToken: () => ref.read(authRepositoryProvider).accessToken(),
  );
});

class UnavailableCloudAiClient implements CloudAiClient {
  const UnavailableCloudAiClient();

  @override
  bool get isAvailable => false;

  @override
  Future<TranscriptionResponse> transcribe({
    required String idempotencyKey,
    required String audioPath,
    required int durationMs,
    required String timezone,
    required bool retainAudio,
    String? languageHint,
    void Function(double progress)? onUploadProgress,
  }) => throw const AppFailure(FailureKind.notConfigured);

  @override
  Future<ExtractionResult> extract({
    required String idempotencyKey,
    required String text,
    required String timezone,
    required DateTime recordedAt,
    required String locale,
  }) => throw const AppFailure(FailureKind.notConfigured);
}

class DioCloudAiClient implements CloudAiClient {
  DioCloudAiClient({required this.config, required this.accessToken, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 60),
              receiveTimeout: const Duration(seconds: 90),
            ),
          );

  final AppConfig config;
  final Future<String?> Function() accessToken;
  final Dio _dio;

  @override
  bool get isAvailable => true;

  Future<Options> _options(String idempotencyKey) async {
    final token = await accessToken();
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, 'not signed in');
    }
    return Options(
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': config.supabaseAnonKey,
        'Idempotency-Key': idempotencyKey,
      },
    );
  }

  @override
  Future<TranscriptionResponse> transcribe({
    required String idempotencyKey,
    required String audioPath,
    required int durationMs,
    required String timezone,
    required bool retainAudio,
    String? languageHint,
    void Function(double progress)? onUploadProgress,
  }) async {
    final file = File(audioPath);
    if (!await file.exists()) {
      throw const AppFailure(FailureKind.invalidResponse, 'audio file missing');
    }
    final form = FormData.fromMap({
      'audio': await MultipartFile.fromFile(audioPath, filename: 'capture.m4a'),
      'duration_ms': durationMs.toString(),
      'timezone': timezone,
      'retain_audio': retainAudio.toString(),
      'language_hint': ?languageHint,
    });
    final res = await _call(
      () async => _dio.post<Map<String, dynamic>>(
        config.functionUrl('transcribe-audio'),
        data: form,
        options: await _options(idempotencyKey),
        onSendProgress: (sent, total) {
          if (total > 0) onUploadProgress?.call(sent / total);
        },
      ),
    );
    final transcript = res['transcript'];
    if (transcript is! String) {
      throw const AppFailure(FailureKind.invalidResponse, 'missing transcript');
    }
    return TranscriptionResponse(transcript, res['language'] as String?);
  }

  @override
  Future<ExtractionResult> extract({
    required String idempotencyKey,
    required String text,
    required String timezone,
    required DateTime recordedAt,
    required String locale,
  }) async {
    final res = await _call(
      () async => _dio.post<Map<String, dynamic>>(
        config.functionUrl('extract-items'),
        data: {
          'text': text,
          'timezone': timezone,
          'recorded_at': recordedAt.toUtc().toIso8601String(),
          'locale': locale,
        },
        options: await _options(idempotencyKey),
      ),
    );
    final result = res['result'];
    if (result is! Map<String, dynamic>) {
      throw const AppFailure(FailureKind.invalidResponse, 'missing result');
    }
    try {
      return ExtractionResult.fromJson(result);
    } catch (e) {
      throw AppFailure(FailureKind.invalidResponse, 'schema: $e');
    }
  }

  Future<Map<String, dynamic>> _call(
    Future<Response<Map<String, dynamic>>> Function() fn,
  ) async {
    try {
      final r = await fn();
      return r.data ?? const {};
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  static AppFailure mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppFailure(FailureKind.timeout);
      case DioExceptionType.connectionError:
        return const AppFailure(FailureKind.offline);
      default:
        break;
    }
    final status = e.response?.statusCode ?? 0;
    final data = e.response?.data;
    final code = data is Map ? data['error'] as String? : null;
    return switch (status) {
      401 || 403 => AppFailure(FailureKind.unauthorized, code ?? ''),
      402 => AppFailure(FailureKind.quotaExceeded, code ?? ''),
      409 => AppFailure(FailureKind.server, code ?? ''), // in progress: retry
      413 => AppFailure(FailureKind.recordingTooLong, code ?? ''),
      429 => AppFailure(
        code == 'rate_limited' ? FailureKind.server : FailureKind.quotaExceeded,
        code ?? '',
      ),
      503 => AppFailure(FailureKind.serviceDisabled, code ?? ''),
      >= 500 => AppFailure(FailureKind.server, code ?? ''),
      _ => AppFailure(FailureKind.unknown, code ?? e.message ?? ''),
    };
  }
}
