import 'package:barcode_wizard/app.dart';
import 'package:barcode_wizard/controllers/theme_controller.dart';
import 'package:barcode_wizard/models/product_item.dart';
import 'package:barcode_wizard/services/demo_items.dart';
import 'package:barcode_wizard/services/item_store.dart';
import 'package:barcode_wizard/services/lookup_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ThemeController> _pumpApp(
  WidgetTester tester, {
  ItemStore? store,
  ProductLookupService? lookup,
  DemoItemSeeder? demoSeeder,
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final themeController = ThemeController();
  await themeController.load();
  await tester.pumpWidget(
    BarcodeWizardApp(
      themeController: themeController,
      localStore: store ?? InMemoryItemStore(),
      lookupService: lookup ?? FakeLookupService(),
      demoSeeder: demoSeeder,
      // No camera in the test environment; manual entry is the
      // path under test, exactly as on an emulator or the web.
      enableCamera: false,
    ),
  );
  await tester.pumpAndSettle();
  return themeController;
}

void main() {
  testWidgets('empty list explains itself and offers scanning', (tester) async {
    await _pumpApp(tester);
    expect(find.text('No saved items yet'), findsOneWidget);
    expect(find.text('Scan a barcode'), findsOneWidget);
  });

  testWidgets('help states local mode when Firebase is unconfigured', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Local mode'), findsOneWidget);
    // No account UI in local mode.
    expect(find.byIcon(Icons.account_circle_outlined), findsNothing);
  });

  testWidgets('manual entry looks up, saves, and lists the item', (
    tester,
  ) async {
    final store = InMemoryItemStore();
    final lookup = FakeLookupService(
      item: const ProductItem(
        code: '3017620422003',
        company: 'Ferrero',
        description: 'Nutella',
        size: '400 g',
      ),
    );
    await _pumpApp(tester, store: store, lookup: lookup);

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '3017620422003');
    await tester.tap(find.text('Look up'));
    await tester.pumpAndSettle();

    // Detail screen for the found item.
    expect(find.text('Nutella'), findsWidgets);
    expect(find.text('3017620422003'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Items'));
    await tester.pumpAndSettle();
    expect(find.text('Nutella'), findsOneWidget);
    expect(lookup.callCount, 1);
  });

  testWidgets('not-found manual entry opens an editable placeholder', (
    tester,
  ) async {
    final lookup = FakeLookupService(error: const LookupHttpStatusError(404));
    await _pumpApp(tester, lookup: lookup);
    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0000000000000');
    await tester.tap(find.text('Look up'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No product found for this barcode'),
      findsOneWidget,
    );
    // Placeholder opens in edit mode: Save is right there.
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('theme picker switches mode and checkmarks the active one', (
    tester,
  ) async {
    final themeController = await _pumpApp(tester);
    expect(themeController.mode, ThemeMode.system);

    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    // Auto is active by default.
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeController.mode, ThemeMode.dark);
  });

  testWidgets('first web visit shows demo items and a dismissible banner', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      store: LocalItemStore(),
      demoSeeder: DemoItemSeeder(isWeb: true),
    );
    expect(find.text('Nutella'), findsOneWidget);
    expect(find.text('Example Widget'), findsOneWidget);
    expect(find.textContaining('Demo items'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss demo items banner'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Demo items'), findsNothing);
    // Items stay; only the banner goes, and dismissal persists.
    expect(find.text('Nutella'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(DemoItemSeeder.bannerDismissedKey), isTrue);
  });

  testWidgets('help offers demo restore on web in local mode', (tester) async {
    await _pumpApp(
      tester,
      store: LocalItemStore(),
      demoSeeder: DemoItemSeeder(isWeb: true),
    );
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Restore demo items'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Restore demo items'), findsOneWidget);
    await tester.tap(find.text('Restore demo items'));
    await tester.pumpAndSettle();
    expect(find.text('Demo items are already here.'), findsOneWidget);
  });

  testWidgets('no demo banner or restore off the web', (tester) async {
    await _pumpApp(tester, demoSeeder: DemoItemSeeder(isWeb: false));
    expect(find.text('No saved items yet'), findsOneWidget);
    expect(find.textContaining('Demo items'), findsNothing);
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Restore demo items'), findsNothing);
  });
}
