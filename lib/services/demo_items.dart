import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product_item.dart';
import 'item_store.dart';

/// The four items a first-time web visitor sees, matching the
/// README screenshots. No image URLs: the demo stays at zero
/// third-party requests.
const List<ProductItem> demoItems = <ProductItem>[
  ProductItem(
    code: '3017620422003',
    company: 'Ferrero',
    description: 'Nutella',
    size: '400 g',
  ),
  ProductItem(
    code: '012345678905',
    company: 'Example Co',
    description: 'Example Widget',
    size: '12 oz',
  ),
  ProductItem(
    code: '737628064502',
    company: 'Example Foods',
    description: 'Thai Peanut Noodle Kit',
    size: '155 g',
  ),
  ProductItem(
    code: '4000417675217',
    company: 'Example Sweets',
    description: 'Chocolate Bar',
    size: '100 g',
  ),
];

/// Seeds [demoItems] into the local store on a first web visit,
/// so the Pages demo shows the list/search/detail flow instead
/// of an empty state.
///
/// Rules, mirroring the starter-example discipline elsewhere:
/// web only (Android/iOS first run stays empty), local store
/// only (the Firestore store is never seeded and demo items
/// never migrate), first visit only (a seeded flag separate
/// from the items key, so deleting every demo item stays
/// deleted), and never over existing data (a visitor who
/// already has an items key — even an empty list — is left
/// exactly as they were).
class DemoItemSeeder {
  DemoItemSeeder({
    SharedPreferences? preferences,
    LocalItemStore? store,
    this.isWeb = kIsWeb,
  }) : _preferences = preferences,
       _store = store ?? LocalItemStore(preferences: preferences);

  static const String seededKey = 'barcode_wizard/demo_items_seeded/v1';
  static const String bannerDismissedKey =
      'barcode_wizard/demo_banner_dismissed/v1';

  /// Injectable so tests can exercise both platforms; the app
  /// passes the default, which is the real platform.
  final bool isWeb;

  SharedPreferences? _preferences;
  final LocalItemStore _store;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// True when any demo item is in [items] (by barcode, so an
  /// edited demo item still counts until it is deleted).
  static bool presentIn(List<ProductItem> items) {
    final codes = demoItems.map((item) => item.code).toSet();
    return items.any((item) => codes.contains(item.code));
  }

  /// Seeds the demo items if this is a first web visit.
  /// Returns true only when items were actually written.
  Future<bool> seedIfFirstVisit() async {
    if (!isWeb) {
      return false;
    }
    final prefs = await _prefs();
    if (prefs.containsKey(seededKey)) {
      return false;
    }
    if (prefs.containsKey(LocalItemStore.storageKey)) {
      // Existing visitor: mark seeding settled and touch
      // nothing, even if their list is currently empty.
      await prefs.setBool(seededKey, true);
      return false;
    }
    for (final item in demoItems) {
      await _store.saveItem(item, 'local');
    }
    await prefs.setBool(seededKey, true);
    return true;
  }

  /// Re-adds any missing demo items, fill-blanks only: an
  /// existing item with a demo barcode (edited or hand-entered)
  /// is never overwritten. Returns how many were added.
  Future<int> restoreMissing() async {
    if (!isWeb) {
      return 0;
    }
    final existing = await _store.fetchItems('local');
    final codes = existing.map((item) => item.code).toSet();
    var added = 0;
    for (final item in demoItems) {
      if (!codes.contains(item.code)) {
        await _store.saveItem(item, 'local');
        added++;
      }
    }
    final prefs = await _prefs();
    await prefs.setBool(seededKey, true);
    return added;
  }

  Future<bool> bannerDismissed() async {
    final prefs = await _prefs();
    return prefs.getBool(bannerDismissedKey) ?? false;
  }

  Future<void> dismissBanner() async {
    final prefs = await _prefs();
    await prefs.setBool(bannerDismissedKey, true);
  }
}
