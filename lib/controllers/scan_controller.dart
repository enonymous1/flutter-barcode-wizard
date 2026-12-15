import 'package:flutter/foundation.dart';

import '../core/scan_deduplicator.dart';
import '../core/validation.dart';
import '../models/product_item.dart';
import '../services/lookup_service.dart';

/// Scanner state. The camera view reports raw codes; this
/// controller deduplicates them, looks the product up, and
/// publishes exactly one result: a found item, a placeholder item
/// when the lookup came up empty (so the user can enter details
/// by hand), or an error message when the lookup itself failed.
/// Ported from Swift v2's `ScannerViewModel`.
class ScanController extends ChangeNotifier {
  ScanController({required this._lookup});

  final ProductLookupService _lookup;
  final ScanDeduplicator _deduplicator = ScanDeduplicator();

  /// The item to show in the detail screen, once a lookup
  /// resolves. Null while scanning or while a lookup is running.
  ProductItem? scannedItem;
  bool isLookingUp = false;
  String? lookupMessage;
  bool cameraDenied = false;

  /// Called for every code the camera reports. Repeats of the
  /// same code inside the deduplication window are ignored, so
  /// one physical scan produces one lookup. Manual entry passes
  /// [force] so re-typing a code always runs.
  Future<void> didScan(String rawCode, {bool force = false}) async {
    final code = Barcode.normalized(rawCode);
    if (!Barcode.isUsable(code)) {
      lookupMessage = 'Enter a barcode first.';
      notifyListeners();
      return;
    }
    if (!force && !_deduplicator.shouldAccept(code)) {
      return;
    }
    isLookingUp = true;
    lookupMessage = null;
    notifyListeners();
    try {
      scannedItem = await _lookup.lookup(code);
    } on LookupHttpStatusError {
      // The provider has no record for this barcode. Hand the
      // user a placeholder to complete by hand instead of a
      // dead end.
      lookupMessage =
          'No product found for this barcode. Enter the details yourself.';
      scannedItem = ProductItem(code: code);
    } on LookupDecodingError {
      lookupMessage =
          'No product found for this barcode. Enter the details yourself.';
      scannedItem = ProductItem(code: code);
    } on LookupNoDataError {
      lookupMessage =
          'No product found for this barcode. Enter the details yourself.';
      scannedItem = ProductItem(code: code);
    } on InvalidBarcodeError {
      lookupMessage = 'That barcode could not be read. Try again.';
    } on LookupNetworkError {
      lookupMessage =
          'Could not reach the product database. '
          'Check your connection and try again.';
    } on Object catch (error) {
      lookupMessage = error.toString();
    } finally {
      isLookingUp = false;
      notifyListeners();
    }
  }

  void setCameraDenied(bool denied) {
    if (cameraDenied == denied) {
      return;
    }
    cameraDenied = denied;
    notifyListeners();
  }

  void reset() {
    scannedItem = null;
    lookupMessage = null;
    notifyListeners();
  }
}
