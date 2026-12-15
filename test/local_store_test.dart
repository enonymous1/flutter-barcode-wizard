import 'package:barcode_wizard/models/product_item.dart';
import 'package:barcode_wizard/services/item_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Local item store', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('items persist across store instances (restart)', () async {
      final first = LocalItemStore();
      await first.saveItem(
        const ProductItem(
          code: '111',
          company: 'Alpha Co',
          description: 'Alpha Widget',
          size: '12 oz',
        ),
        'local',
      );
      // A fresh instance over the same preferences is a restart.
      final second = LocalItemStore();
      final items = await second.fetchItems('local');
      expect(items, hasLength(1));
      expect(items.single.description, 'Alpha Widget');
      expect(items.single.size, '12 oz');
    });

    test('saving the same barcode replaces, delete removes', () async {
      final store = LocalItemStore();
      await store.saveItem(
        const ProductItem(code: '111', description: 'First'),
        'local',
      );
      await store.saveItem(
        const ProductItem(code: '222', description: 'Second'),
        'local',
      );
      await store.saveItem(
        const ProductItem(code: '111', description: 'Updated'),
        'local',
      );
      var items = await store.fetchItems('local');
      expect(items, hasLength(2));
      expect(
        items.firstWhere((item) => item.code == '111').description,
        'Updated',
      );

      await store.deleteItem(const ProductItem(code: '111'), 'local');
      items = await store.fetchItems('local');
      expect(items, hasLength(1));
      expect(items.single.code, '222');
    });

    test('a corrupt record does not take the whole list down', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalItemStore.storageKey:
            '[{"code":"111","description":"Good"},{"company":"No code"}]',
      });
      final store = LocalItemStore();
      final items = await store.fetchItems('local');
      expect(items, hasLength(1));
      expect(items.single.code, '111');
    });
  });
}
