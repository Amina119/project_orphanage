import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// JSON response encoded as UTF-8, like Flask sends it.
http.Response jsonResponse(Object body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

ApiClient clientWith(MockClientHandler handler, {Duration? timeout}) =>
    ApiClient(
      httpClient: MockClient(handler),
      baseUrl: 'http://api.test',
      timeout: timeout ?? const Duration(seconds: 15),
    );

void main() {
  group('successful calls', () {
    test('GET builds the URL with query parameters and decodes JSON', () async {
      late http.Request sent;
      final api = clientWith((request) async {
        sent = request;
        return jsonResponse({'items': [], 'next_before': null}, 200);
      });

      final json = await api.get('/api/donations', query: {'limit': '5'});

      expect(sent.method, 'GET');
      expect(sent.url.toString(), 'http://api.test/api/donations?limit=5');
      expect(sent.headers['Accept'], 'application/json');
      expect(json['items'], isEmpty);
    });

    test('POST sends a JSON body', () async {
      late http.Request sent;
      final api = clientWith((request) async {
        sent = request;
        return jsonResponse({
          'id': 1,
          'reference': 'DON-x',
          'status': 'pending',
        }, 201);
      });

      await api.post(
        '/api/donations',
        body: {'amount': 1000, 'method': 'paypal'},
      );

      expect(sent.method, 'POST');
      expect(sent.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(sent.body), {'amount': 1000, 'method': 'paypal'});
    });

    test('French accents are decoded correctly', () async {
      final api = clientWith(
        (_) async => jsonResponse({'display_name': 'Aïssatou Éloïse'}, 200),
      );
      final json = await api.get('/x');
      expect(json['display_name'], 'Aïssatou Éloïse');
    });
  });

  group('API errors become ApiException', () {
    test('400 keeps the French message and the field errors', () async {
      final api = clientWith(
        (_) async => jsonResponse({
          'error': 'Données invalides.',
          'fields': {
            'phone': ['Numéro camerounais invalide.'],
            'amount': [
              'Le montant doit être compris entre 100 et 5 000 000 FCFA.',
            ],
          },
        }, 400),
      );

      final error = await _catch(api.post('/api/donations', body: {}));

      expect(error.statusCode, 400);
      expect(error.message, 'Données invalides.');
      expect(error.fieldError('phone'), 'Numéro camerounais invalide.');
      expect(error.fieldError('amount'), contains('5 000 000'));
      expect(error.fieldError('method'), isNull);
      expect(error.isNetworkError, isFalse);
    });

    test('409 without fields', () async {
      final api = clientWith(
        (_) async => jsonResponse({
          'error':
              "Le nom ne peut être ajouté qu'après la confirmation du paiement.",
        }, 409),
      );

      final error = await _catch(api.patch('/api/donations/1/donor', body: {}));

      expect(error.statusCode, 409);
      expect(error.message, startsWith('Le nom ne peut'));
      expect(error.fieldErrors, isEmpty);
    });

    test('a non-JSON error page gives a generic message', () async {
      final api = clientWith(
        (_) async => http.Response('<html>Bad Gateway</html>', 502),
      );
      final error = await _catch(api.get('/api/health'));
      expect(error.statusCode, 502);
      expect(error.message, AppStrings.errorUnknown);
    });

    test('a 200 that is not a JSON object is an invalid response', () async {
      final api = clientWith((_) async => http.Response('not json', 200));
      final error = await _catch(api.get('/api/health'));
      expect(error.message, AppStrings.errorInvalidResponse);
    });
  });

  group('network problems become ApiException', () {
    test('no connection', () async {
      final api = clientWith(
        (_) async => throw http.ClientException('Connection refused'),
      );
      final error = await _catch(api.get('/api/health'));
      expect(error.message, AppStrings.errorNoConnection);
      expect(error.isNetworkError, isTrue);
    });

    test('timeout', () async {
      final api = clientWith(
        (_) => Completer<http.Response>().future, // never answers
        timeout: const Duration(milliseconds: 50),
      );
      final error = await _catch(api.get('/api/health'));
      expect(error.message, AppStrings.errorTimeout);
      expect(error.isNetworkError, isTrue);
    });
  });
}

/// Awaits [future] and returns the ApiException it throws.
Future<ApiException> _catch(Future<Object?> future) async {
  try {
    await future;
  } on ApiException catch (e) {
    return e;
  }
  fail('Expected an ApiException');
}
