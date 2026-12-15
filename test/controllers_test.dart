import 'package:barcode_wizard/controllers/auth_controller.dart';
import 'package:barcode_wizard/controllers/item_list_controller.dart';
import 'package:barcode_wizard/controllers/scan_controller.dart';
import 'package:barcode_wizard/models/product_item.dart';
import 'package:barcode_wizard/services/auth_service.dart';
import 'package:barcode_wizard/services/item_store.dart';
import 'package:barcode_wizard/services/lookup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Scanner controller', () {
    test('a found barcode becomes the scanned item', () async {
      const found = ProductItem(
        code: '012345678905',
        company: 'Example Co',
        description: 'Example Widget',
      );
      final lookup = FakeLookupService(item: found);
      final controller = ScanController(lookup: lookup);
      await controller.didScan('012345678905');
      expect(controller.scannedItem, found);
      expect(controller.lookupMessage, isNull);
      expect(lookup.callCount, 1);
    });

    test('scanning the same code twice runs one lookup', () async {
      final lookup = FakeLookupService(
        item: const ProductItem(code: '012345678905'),
      );
      final controller = ScanController(lookup: lookup);
      await controller.didScan('012345678905');
      await controller.didScan('012345678905');
      expect(lookup.callCount, 1);
    });

    test('a not-found barcode becomes an editable placeholder', () async {
      final lookup = FakeLookupService(error: const LookupHttpStatusError(404));
      final controller = ScanController(lookup: lookup);
      await controller.didScan('012345678905');
      expect(controller.scannedItem?.code, '012345678905');
      expect(controller.scannedItem?.isPlaceholder, isTrue);
      expect(controller.lookupMessage, isNotNull);
    });

    test('a network failure is a message, not a blank item', () async {
      final lookup = FakeLookupService(error: const LookupNetworkError());
      final controller = ScanController(lookup: lookup);
      await controller.didScan('012345678905');
      expect(controller.scannedItem, isNull);
      expect(controller.lookupMessage, isNotNull);
    });
  });

  group('Item list controller', () {
    test('list loads, searches, saves, and deletes', () async {
      final store = InMemoryItemStore(const <ProductItem>[
        ProductItem(
          code: '111',
          company: 'Alpha Co',
          description: 'Alpha Widget',
        ),
        ProductItem(
          code: '222',
          company: 'Beta Co',
          description: 'Beta Widget',
        ),
      ]);
      final controller = ItemListController(store: store, userId: 'test-user');
      await controller.load();
      expect(controller.items, hasLength(2));

      controller.setSearchText('beta');
      expect(controller.filteredItems, hasLength(1));
      expect(controller.filteredItems.single.code, '222');
      controller.setSearchText('');

      await controller.save(
        const ProductItem(code: '333', description: 'Gamma Widget'),
      );
      expect(controller.items, hasLength(3));

      await controller.delete(const ProductItem(code: '111'));
      expect(controller.items, hasLength(2));
      expect(controller.items.every((item) => item.code != '111'), isTrue);
    });

    test('saving the same barcode updates instead of duplicating', () async {
      final controller = ItemListController(
        store: InMemoryItemStore(),
        userId: 'test-user',
      );
      await controller.save(
        const ProductItem(code: '111', description: 'First'),
      );
      await controller.save(
        const ProductItem(code: '111', description: 'Updated'),
      );
      expect(controller.items, hasLength(1));
      expect(controller.items.single.description, 'Updated');
    });
  });

  group('Auth controller', () {
    test('auth form reports one problem at a time', () {
      final controller = AuthController(service: FakeAuthService());
      controller
        ..email = 'not-an-email'
        ..password = 'long-enough';
      expect(controller.formProblem, isNotNull);

      controller
        ..email = 'user@example.com'
        ..password = 'short';
      expect(controller.formProblem, isNotNull);

      controller.password = 'long-enough';
      expect(controller.formProblem, isNull);
    });

    test('register then sign out then sign in with the fake', () async {
      final controller = AuthController(service: FakeAuthService());
      controller
        ..mode = AuthMode.register
        ..email = 'user@example.com'
        ..password = 'long-enough'
        ..passwordConfirmation = 'long-enough';
      await controller.submit();
      expect(controller.user?.email, 'user@example.com');

      await controller.signOut();
      expect(controller.user, isNull);

      controller
        ..mode = AuthMode.signIn
        ..password = 'wrong-password';
      await controller.submit();
      expect(controller.user, isNull);
      expect(controller.message, isNotNull);
    });
  });
}
