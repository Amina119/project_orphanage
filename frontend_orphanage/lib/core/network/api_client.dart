import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../strings/app_strings.dart';

/// Every failure of an API call, with a French message ready to show.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  /// Message for the user (the server's French message when there is one).
  final String message;

  /// HTTP status, or null for network problems (timeout, no connection...).
  final int? statusCode;

  /// Validation errors per field, from the API's `"fields"`:
  /// `{"phone": ["Numéro camerounais invalide..."]}`.
  final Map<String, List<String>> fieldErrors;

  bool get isNetworkError => statusCode == null;

  /// First error message for a form field, or null.
  String? fieldError(String field) {
    final errors = fieldErrors[field];
    return (errors == null || errors.isEmpty) ? null : errors.first;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Thin wrapper around `http`: base URL, JSON encoding/decoding, timeouts,
/// and conversion of every error into an [ApiException].
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl, Duration? timeout})
    : _http = httpClient ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
      _timeout = timeout ?? AppConfig.requestTimeout;

  final http.Client _http;
  final String _baseUrl;
  final Duration _timeout;

  static const _jsonHeaders = {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  /// [headers] are added to the JSON headers (the admin area sends its
  /// `Authorization: Bearer ...` this way).
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) => _send('GET', path, query: query, headers: headers);

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _send('POST', path, body: body, headers: headers);

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _send('PATCH', path, body: body, headers: headers);

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _send('PUT', path, body: body, headers: headers);

  /// GET returning the raw body (e.g. a CSV file). Errors are still
  /// converted to [ApiException] from the JSON error body.
  Future<List<int>> getBytes(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    final response = await _exchange('GET', path, query, null, headers);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    throw _toException(response.statusCode, _decode(response));
  }

  void close() => _http.close();

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
  }) async {
    final response = await _exchange(method, path, query, body, headers);
    final decoded = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      throw ApiException(
        AppStrings.errorInvalidResponse,
        statusCode: response.statusCode,
      );
    }
    throw _toException(response.statusCode, decoded);
  }

  /// Sends the request; converts network failures to [ApiException].
  Future<http.Response> _exchange(
    String method,
    String path,
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    final request = http.Request(method, uri)..headers.addAll(_jsonHeaders);
    if (headers != null) request.headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(AppStrings.errorTimeout);
    } on http.ClientException {
      // No network, server down, CORS refused (web), DNS failure...
      throw const ApiException(AppStrings.errorNoConnection);
    }
    return response;
  }

  /// Body as JSON, or null if empty or not JSON (e.g. a proxy's HTML page).
  Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      // Decode bytes as UTF-8 explicitly: French accents must survive.
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  /// Turns `{"error": "...", "fields": {...}}` into an [ApiException].
  ApiException _toException(int statusCode, Object? body) {
    if (body is Map<String, dynamic>) {
      final error = body['error'];
      return ApiException(
        error is String && error.isNotEmpty ? error : AppStrings.errorUnknown,
        statusCode: statusCode,
        fieldErrors: _parseFields(body['fields']),
      );
    }
    return ApiException(AppStrings.errorUnknown, statusCode: statusCode);
  }

  static Map<String, List<String>> _parseFields(Object? fields) {
    if (fields is! Map) return const {};
    return {
      for (final entry in fields.entries)
        entry.key.toString(): switch (entry.value) {
          final List<dynamic> list => list.map((e) => e.toString()).toList(),
          final Object value => [value.toString()],
          null => const <String>[],
        },
    };
  }
}
