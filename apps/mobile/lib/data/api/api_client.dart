import 'package:dio/dio.dart';

import 'dtos.dart';

export 'dtos.dart';

/// Failure talking to the backend.
///
/// [statusCode] is null for network failures (server down, timeout) — those
/// are retried by the outbox. 4xx are the client's fault and are parked.
class ApiException implements Exception {
  const ApiException({this.statusCode, this.reason, required this.message});

  final int? statusCode;

  /// `reason` field of 410 responses: expired | used | revoked.
  final String? reason;
  final String message;

  bool get isNetwork => statusCode == null;
  bool get isClientError =>
      statusCode != null && statusCode! >= 400 && statusCode! < 500;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  @override
  String toString() =>
      'ApiException(${statusCode ?? 'network'}${reason != null ? ' $reason' : ''}: $message)';
}

/// Thin typed client for `/v1` (CLAUDE.md §7.2). Every method throws
/// [ApiException] on failure.
class ApiClient {
  ApiClient({required String baseUrl, required this._tokenProvider, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 5),
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              contentType: Headers.jsonContentType,
              responseType: ResponseType.json,
            ),
          ) {
    _dio.options.baseUrl = baseUrl;
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenProvider();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final Future<String?> Function() _tokenProvider;

  Future<RedeemResponse> redeemInvite(String code) async =>
      RedeemResponse.fromJson(
        await _post('/auth/invite/redeem', {'code': code}),
      );

  Future<void> registerDevice(String deviceId) =>
      _post('/devices', {'deviceId': deviceId});

  Future<BatchResult> uploadEvents(List<EventDto> events) async =>
      BatchResult.fromJson(
        await _post('/events/batch', {
          'events': events.map((e) => e.toJson()).toList(),
        }),
      );

  Future<IdempotentResult> postSession(SessionDto s) async =>
      IdempotentResult.fromJson(await _post('/sessions', s.toJson()));

  Future<IdempotentResult> postCheckin(CheckinDto c) async =>
      IdempotentResult.fromJson(await _post('/checkins', c.toJson()));

  Future<void> postConsent(ConsentDto c) => _post('/me/consents', c.toJson());

  /// `{participant, consents, devices, events, sessions, checkins}`.
  Future<Map<String, dynamic>> exportMe() =>
      _send(() => _dio.get<Object?>('/me/export'));

  Future<void> deleteMe() => _send(() => _dio.delete<Object?>('/me'));

  /// True when `GET /health` answers `{ok:true}` within a few seconds.
  Future<bool> health() async {
    try {
      final r = await _dio.get<Object?>(
        '/health',
        options: Options(
          sendTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 3),
        ),
      );
      final data = r.data;
      return data is Map && data['ok'] == true;
    } on Object {
      return false;
    }
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) =>
      _send(() => _dio.post<Object?>(path, data: body));

  Future<Map<String, dynamic>> _send(
    Future<Response<Object?>> Function() call,
  ) async {
    try {
      final r = await call();
      final data = r.data;
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return data.cast<String, dynamic>();
      return const {};
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  static ApiException _map(DioException e) {
    final res = e.response;
    if (res == null) {
      // No HTTP response: keep the log line short and readable. Dio's own
      // message is a long paragraph that is noise in the sync log.
      final message = switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => 'server timed out',
        DioExceptionType.connectionError => 'server unreachable',
        _ => e.type.name,
      };
      return ApiException(message: message);
    }
    final data = res.data;
    String? reason;
    String message = res.statusMessage ?? 'HTTP ${res.statusCode}';
    if (data is Map) {
      reason = data['reason'] as String?;
      final m = data['message'];
      if (m is String) message = m;
      if (m is List && m.isNotEmpty) message = m.join('; ');
    }
    return ApiException(
      statusCode: res.statusCode,
      reason: reason,
      message: message,
    );
  }
}
