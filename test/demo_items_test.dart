import 'dart:convert';

import 'package:barcode_wizard/models/product_item.dart';
import 'package:barcode_wizard/services/demo_items.dart';
import 'package:barcode_wizard/services/item_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Demo item seeding (web, local mode)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('first web visit seeds the four screenshot items', () async {
      final seeder = DemoItemSeeder(isWeb: true);
      expect(await seeder.seedIfFirstVisit(), isTrue);

      final items = await LocalItemStore().fetchItems('local');
      expect(items, hasLength(4));
      expect(
        items.map((item) => item.description),
        containsAll(<String>[
          'Nutella',
          'Example Widget',
          'Thai Peanut Noodle Kit',
          'Chocolate Bar',
        ]),
      );
      // No image URLs: the demo makes zero third-party requests.
      expect(items.every((item) => item.imageUrl == null), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(DemoItemSeeder.seededKey), isTrue);
    });

    test('deleting every demo item stays deleted', () async {
      final seeder = DemoItemSeeder(isWeb: true);
      await seeder.seedIfFirstVisit();
      final store = LocalItemStore();
      for (final item in await store.fetchItems('local')) {
        await store.deleteItem(item, 'local');
      }
      expect(await store.fetchItems('local'), isEmpty);

      // A fresh seeder is a reload: no reseed.
      expect(await DemoItemSeeder(isWeb: true).seedIfFirstVisit(), isFalse);
      expect(await store.fetchItems('local'), isEmpty);
    });

    test('existing items are untouched', () async {
      const hand = ProductItem(
        code: '999',
        company: 'Mine',
        description: 'Hand-entered',
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalItemStore.storageKey: jsonEncode(<Map<String, dynamic>>[
          hand.toJson(),
        ]),
      });
      expect(await DemoItemSeeder(isWeb: true).seedIfFirstVisit(), isFalse);
      final items = await LocalItemStore().fetchItems('local');
      expect(items, <ProductItem>[hand]);
    });

    test('an existing empty list is untouched', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocalItemStore.storageKey: '[]',
      });
      expect(await DemoItemSeeder(isWeb: true).seedIfFirstVisit(), isFalse);
      expect(await LocalItemStore().fetchItems('local'), isEmpty);
    });

    test('non-web never seeds', () async {
      expect(await DemoItemSeeder(isWeb: false).seedIfFirstVisit(), isFalse);
      expect(await DemoItemSeeder(isWeb: false).restoreMissing(), 0);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(LocalItemStore.storageKey), isFalse);
      expect(prefs.containsKey(DemoItemSeeder.seededKey), isFalse);
    });

    test('restore fills blanks without overwriting', () async {
      final store = LocalItemStore();
      // An edited demo item and a hand-entered item.
      await store.saveItem(
        const ProductItem(
          code: '3017620422003',
          company: 'Ferrero',
          description: 'Nutella (mine)',
          size: '750 g',
        ),
        'local',
      );
      await store.saveItem(
        const ProductItem(code: '999', description: 'Hand-entered'),
        'local',
      );

      final seeder = DemoItemSeeder(isWeb: true);
      expect(await seeder.restoreMissing(), 3);
      final items = await store.fetchItems('local');
      expect(items, hasLength(5));
      final nutella = items.firstWhere((item) => item.code == '3017620422003');
      expect(nutella.description, 'Nutella (mine)');
      expect(nutella.size, '750 g');
      expect(
        items.firstWhere((item) => item.code == '999').description,
        'Hand-entered',
      );
      // Restoring again adds nothing.
      expect(await seeder.restoreMissing(), 0);
    });

    test('banner dismissal persists', () async {
      final seeder = DemoItemSeeder(isWeb: true);
      expect(await seeder.bannerDismissed(), isFalse);
      await seeder.dismissBanner();
      expect(await DemoItemSeeder(isWeb: true).bannerDismissed(), isTrue);
    });

    test('presentIn matches demo barcodes only', () {
      expect(DemoItemSeeder.presentIn(demoItems), isTrue);
      expect(
        DemoItemSeeder.presentIn(const <ProductItem>[
          ProductItem(code: '999', description: 'Mine'),
        ]),
        isFalse,
      );
      expect(DemoItemSeeder.presentIn(const <ProductItem>[]), isFalse);
    });
  });
}
