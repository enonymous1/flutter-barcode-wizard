import 'dart:convert';

import 'package:barcode_wizard/services/lookup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _foundBody = '''
{
  "status": 1,
  "code": "3017620422003",
  "product": {
    "product_name": "Nutella",
    "brands": "Ferrero",
    "quantity": "400 g",
    "image_front_url": "https://images.example/nutella.jpg"
  }
}
''';

const String _notFoundBody =
    '{"status": 0, "status_verbose": "product not found"}';

void main() {
  group('Open Food/Products Facts lookup', () {
    test('maps a found product and identifies itself', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(_foundBody, 200);
      });
      final service = OpenFactsLookupService(client: client);
      final item = await service.lookup('3017620422003');
      expect(item.code, '3017620422003');
      expect(item.description, 'Nutella');
      expect(item.company, 'Ferrero');
      expect(item.size, '400 g');
      expect(item.imageUrl, 'https://images.example/nutella.jpg');
      expect(requests, hasLength(1));
      expect(requests.single.url.host, 'world.openfoodfacts.org');
      expect(requests.single.url.path, '/api/v2/product/3017620422003.json');
      expect(
        requests.single.headers['User-Agent'],
        OpenFactsLookupService.userAgent,
      );
    });

    test('falls through to Open Products Facts on a miss', () async {
      final hosts = <String>[];
      final client = MockClient((request) async {
        hosts.add(request.url.host);
        if (request.url.host.contains('openfoodfacts')) {
          return http.Response(_notFoundBody, 200);
        }
        return http.Response(_foundBody, 200);
      });
      final service = OpenFactsLookupService(client: client);
      final item = await service.lookup('3017620422003');
      expect(item.description, 'Nutella');
      expect(hosts, <String>[
        'world.openfoodfacts.org',
        'world.openproductsfacts.org',
      ]);
    });

    test('a miss at both sources is a 404 typed error', () async {
      final client = MockClient(
        (request) async => http.Response(_notFoundBody, 200),
      );
      final service = OpenFactsLookupService(client: client);
      await expectLater(
        service.lookup('0000000000000'),
        throwsA(
          isA<LookupHttpStatusError>().having(
            (e) => e.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });

    test('an HTTP 404 is also a miss, not a crash', () async {
      final client = MockClient(
        (request) async => http.Response('not found', 404),
      );
      final service = OpenFactsLookupService(client: client);
      await expectLater(
        service.lookup('0000000000000'),
        throwsA(isA<LookupHttpStatusError>()),
      );
    });

    test('network failure is a typed network error', () async {
      final client = MockClient((request) async {
        throw http.ClientException('connection refused', request.url);
      });
      final service = OpenFactsLookupService(client: client);
      await expectLater(
        service.lookup('3017620422003'),
        throwsA(isA<LookupNetworkError>()),
      );
    });

    test('malformed JSON is a typed decoding error', () async {
      final client = MockClient(
        (request) async => http.Response('not json', 200),
      );
      final service = OpenFactsLookupService(client: client);
      await expectLater(
        service.lookup('3017620422003'),
        throwsA(isA<LookupDecodingError>()),
      );
    });

    test('an empty barcode never reaches the network', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls += 1;
        return http.Response(_foundBody, 200);
      });
      final service = OpenFactsLookupService(client: client);
      await expectLater(
        service.lookup('   '),
        throwsA(isA<InvalidBarcodeError>()),
      );
      expect(calls, 0);
    });

    test('product mapping tolerates missing fields', () {
      final item = OpenFactsLookupService.mapOpenFactsProduct(
        '123',
        jsonDecode('{"product_name_en": "Widget"}') as Map<String, dynamic>,
      );
      expect(item.description, 'Widget');
      expect(item.company, '');
      expect(item.size, '');
      expect(item.imageUrl, isNull);
    });
  });
}
