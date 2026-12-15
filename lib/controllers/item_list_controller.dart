import 'package:flutter/foundation.dart';

import '../models/product_item.dart';
import '../services/item_store.dart';

/// The saved-items list. The list owns its load: it fetches, then
/// publishes, and the view renders the result, a loading state,
/// or an error with a retry button. Ported from Swift v2's
/// `ItemListViewModel`, with the store swappable so signing in
/// can switch local -> Firestore without rebuilding the screen.
class ItemListController extends ChangeNotifier {
  ItemListController({required this._store, required this._userId});

  ItemStore _store;
  String _userId;

  List<ProductItem> items = <ProductItem>[];
  String searchText = '';
  bool isLoading = false;
  String? errorMessage;

  List<ProductItem> get filteredItems {
    if (searchText.isEmpty) {
      return items;
    }
    final needle = searchText.toLowerCase();
    return items.where((item) {
      return item.code.toLowerCase().contains(needle) ||
          item.company.toLowerCase().contains(needle) ||
          item.description.toLowerCase().contains(needle);
    }).toList();
  }

  /// Points the list at a different store/user (local <-> signed
  /// in) and reloads. The previous store's items are left exactly
  /// as they were — no silent migration.
  Future<void> switchStore(ItemStore store, String userId) async {
    _store = store;
    _userId = userId;
    await load();
  }

  void setSearchText(String value) {
    searchText = value;
    notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      items = await _store.fetchItems(_userId);
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> delete(ProductItem item) async {
    try {
      await _store.deleteItem(item, _userId);
      items = items.where((existing) => existing.code != item.code).toList();
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = error.toString();
    }
    notifyListeners();
  }

  Future<void> save(ProductItem item) async {
    try {
      await _store.saveItem(item, _userId);
      final list = items.where((e) => e.code != item.code).toList()
        ..add(item)
        ..sort(
          (a, b) => a.displayTitle.toLowerCase().compareTo(
            b.displayTitle.toLowerCase(),
          ),
        );
      items = list;
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = error.toString();
    }
    notifyListeners();
  }
}
