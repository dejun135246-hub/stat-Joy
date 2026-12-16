import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Minimal JSON REST client for the Android app.
///
/// Configure the API origin at build time with:
/// --dart-define=STARJOY_API_BASE_URL=https://api.example.com
class ApiClient {
  ApiClient({
    required String baseUrl,
    HttpClient? httpClient,
    this.timeout = const Duration(seconds: 20),
  })  : _baseUri = Uri.parse(baseUrl),
        _httpClient = httpClient ?? HttpClient();

  final Uri _baseUri;
  final HttpClient _httpClient;
  final Duration timeout;

  Future<Map<String, dynamic>> get(
    String path, {
    String? accessToken,
  }) {
    return _send('GET', path, accessToken: accessToken);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?> body = const {},
    String? accessToken,
  }) {
    return _send('POST', path, body: body, accessToken: accessToken);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    required Map<String, Object?> body,
    String? accessToken,
  }) {
    return _send('PATCH', path, body: body, accessToken: accessToken);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? accessToken,
  }) async {
    final uri = _baseUri.resolve(path);
    try {
      final request = await _httpClient.openUrl(method, uri).timeout(timeout);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (accessToken != null && accessToken.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      }
      if (body != null) {
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(timeout);
      final responseText = await utf8.decoder.bind(response).join().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        var message = '伺服器暫時無法處理請求';
        try {
          final decoded = jsonDecode(responseText);
          if (decoded is Map<String, dynamic>) {
            if (decoded['message'] is String) {
              message = decoded['message'] as String;
            } else if (decoded['error'] is Map<String, dynamic>) {
              final error = decoded['error'] as Map<String, dynamic>;
              if (error['message'] is String) {
                message = error['message'] as String;
              }
            }
          }
        } on FormatException {
          // Keep the safe generic message for non-JSON error responses.
        }
        throw ApiException(response.statusCode, message);
      }

      if (responseText.isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(responseText);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException(502, '伺服器回應格式不正確');
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException(408, '連線逾時，請稍後再試');
    } on SocketException {
      throw const ApiException(0, '目前無法連線，請檢查網路');
    } on FormatException {
      throw const ApiException(502, '伺服器回應格式不正確');
    }
  }

  void close() => _httpClient.close(force: true);
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}
