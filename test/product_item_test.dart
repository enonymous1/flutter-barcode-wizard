import 'package:barcode_wizard/models/product_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Product item decoding', () {
    test('decodes the legacy snake_case payload', () {
      const json = '''
      {
        "code": "012345678905",
        "company": "Example Co",
        "description": "Example Widget",
        "img_url": "https://example.com/widget.png",
        "size": "12 oz"
      }
      ''';
      final item = ProductItem.decode(json);
      expect(item.code, '012345678905');
      expect(item.company, 'Example Co');
      expect(item.description, 'Example Widget');
      expect(item.imageUrl, 'https://example.com/widget.png');
      expect(item.size, '12 oz');
      expect(item.id, item.code);
      expect(item.isPlaceholder, isFalse);
      expect(item.displayTitle, 'Example Widget');
    });

    test('missing optional fields decode to empty values, not failure', () {
      final item = ProductItem.decode('{"code": "012345678905"}');
      expect(item.company, '');
      expect(item.description, '');
      expect(item.imageUrl, isNull);
      expect(item.size, '');
      expect(item.isPlaceholder, isTrue);
      expect(item.displayTitle, '012345678905');
    });

    test('a record without a code fails to decode', () {
      expect(
        () => ProductItem.decode('{"company": "Example Co"}'),
        throwsFormatException,
      );
    });

    test('malformed JSON fails to decode', () {
      expect(() => ProductItem.decode('not json'), throwsFormatException);
    });

    test('toJson round-trips through fromJson with img_url key', () {
      const item = ProductItem(
        code: '012345678905',
        company: 'Example Co',
        description: 'Example Widget',
        imageUrl: 'https://example.com/widget.png',
        size: '12 oz',
      );
      final json = item.toJson();
      expect(json['img_url'], 'https://example.com/widget.png');
      expect(ProductItem.fromJson(json), item);
    });
  });
}
