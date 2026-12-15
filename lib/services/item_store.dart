import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product_item.dart';

/// Persistence for scanned items, behind an interface so the list
/// controller and tests can use an in-memory or local store.
///
/// v3 is hybrid: the local store is the default so the app runs
/// with zero setup, and the Firestore store takes over when
/// Firebase is configured and a user is signed in. Local items are
/// never silently migrated or overwritten — see the README.
abstract interface class ItemStore {
  Future<List<ProductItem>> fetchItems(String userId);
  Future<void> saveItem(ProductItem item, String userId);
  Future<void> deleteItem(ProductItem item, String userId);
}

List<ProductItem> _sortedByTitle(List<ProductItem> items) {
  final sorted = List<ProductItem>.of(items);
  sorted.sort(
    (a, b) =>
        a.displayTitle.toLowerCase().compareTo(b.displayTitle.toLowerCase()),
  );
  return sorted;
}

/// In-memory store for previews and tests.
class InMemoryItemStore implements ItemStore {
  InMemoryItemStore([List<ProductItem> items = const <ProductItem>[]])
    : _items = <String, List<ProductItem>>{
        'test-user': List<ProductItem>.of(items),
      };

  final Map<String, List<ProductItem>> _items;

  @override
  Future<List<ProductItem>> fetchItems(String userId) async {
    return _sortedByTitle(_items[userId] ?? const <ProductItem>[]);
  }

  @override
  Future<void> saveItem(ProductItem item, String userId) async {
    final list = _items.putIfAbsent(userId, () => <ProductItem>[]);
    list.removeWhere((existing) => existing.code == item.code);
    list.add(item);
  }

  @override
  Future<void> deleteItem(ProductItem item, String userId) async {
    _items[userId]?.removeWhere((existing) => existing.code == item.code);
  }
}

/// On-device store backed by shared_preferences: one JSON list
/// under a versioned key. This is the zero-setup default — items
/// survive restarts, never leave the device, and belong to no
/// account, so [userId] is ignored.
class LocalItemStore implements ItemStore {
  LocalItemStore({this._preferences});

  static const String storageKey = 'barcode_wizard/items/v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<List<ProductItem>> _readAll() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return <ProductItem>[];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      return <ProductItem>[];
    }
    final items = <ProductItem>[];
    for (final entry in decoded) {
      if (entry is Map<String, dynamic>) {
        try {
          items.add(ProductItem.fromJson(entry));
        } on FormatException {
          // One corrupt record must not take the whole list down
          // with it; skip it and keep the rest.
          continue;
        }
      }
    }
    return items;
  }

  Future<void> _writeAll(List<ProductItem> items) async {
    final prefs = await _prefs();
    await prefs.setString(
      storageKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  @override
  Future<List<ProductItem>> fetchItems(String userId) async {
    return _sortedByTitle(await _readAll());
  }

  @override
  Future<void> saveItem(ProductItem item, String userId) async {
    final items = await _readAll();
    items.removeWhere((existing) => existing.code == item.code);
    items.add(item);
    await _writeAll(items);
  }

  @override
  Future<void> deleteItem(ProductItem item, String userId) async {
    final items = await _readAll();
    items.removeWhere((existing) => existing.code == item.code);
    await _writeAll(items);
  }
}

/// Cloud Firestore at `users/{uid}/items/{barcode}`, the same
/// layout as Swift v2. The document ID is the barcode, so saving
/// the same item twice overwrites it instead of duplicating it.
///
/// Only constructed after Firebase has been initialized from
/// supplied configuration; the app never touches Firestore in
/// local mode.
class FirestoreItemStore implements ItemStore {
  FirestoreItemStore({this._firestore});

  FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ??= FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return _db.collection('users').doc(userId).collection('items');
  }

  @override
  Future<List<ProductItem>> fetchItems(String userId) async {
    final snapshot = await _collection(userId).get();
    final items = snapshot.docs.map((document) {
      final item = ProductItem.fromJson(document.data());
      // The document ID is authoritative: a stored record whose
      // `code` field disagrees with its ID still loads under the
      // barcode it was saved as.
      return ProductItem(
        code: document.id,
        company: item.company,
        description: item.description,
        imageUrl: item.imageUrl,
        size: item.size,
      );
    }).toList();
    return _sortedByTitle(items);
  }

  @override
  Future<void> saveItem(ProductItem item, String userId) {
    return _collection(userId).doc(item.code).set(item.toJson());
  }

  @override
  Future<void> deleteItem(ProductItem item, String userId) {
    return _collection(userId).doc(item.code).delete();
  }
}
