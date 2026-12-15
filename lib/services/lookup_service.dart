import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/validation.dart';
import '../models/product_item.dart';

/// What can go wrong in a product lookup. Mirrors Swift v2's
/// `LookupError`: callers get a typed error and can tell the user
/// "not found, enter it yourself" instead of presenting a blank
/// item as if the lookup had succeeded.
sealed class LookupError implements Exception {
  const LookupError();
}

/// The barcode was empty or otherwise unusable.
class InvalidBarcodeError extends LookupError {
  const InvalidBarcodeError();
}

/// The provider answered with a non-200 HTTP status. A 404 means
/// "no record for this barcode".
class LookupHttpStatusError extends LookupError {
  const LookupHttpStatusError(this.statusCode);

  final int statusCode;
}

/// The provider answered without usable data.
class LookupNoDataError extends LookupError {
  const LookupNoDataError();
}

/// The provider's payload could not be decoded.
class LookupDecodingError extends LookupError {
  const LookupDecodingError();
}

/// The provider could not be reached at all.
class LookupNetworkError extends LookupError {
  const LookupNetworkError();
}

/// Looks a barcode up in a product database. Behind an interface
/// so the scanner controller and the tests can substitute a fake
/// without touching the network.
abstract interface class ProductLookupService {
  Future<ProductItem> lookup(String barcode);
}

/// Open Food Facts first, then Open Products Facts — the free,
/// no-key sources this project already knows from
/// product-lookup-poc.
///
/// The Swift versions used Barcode Monster. It was already flaky
/// in 2023, and on 2026-12-15 its API endpoint returned HTTP 502,
/// so v3 replaces the provider behind the same interface. A
/// barcode neither source knows throws [LookupHttpStatusError]
/// with 404, which the scanner turns into an editable placeholder.
class OpenFactsLookupService implements ProductLookupService {
  OpenFactsLookupService({
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
    List<Uri>? sources,
  }) : _client = client ?? http.Client(),
       _sources =
           sources ??
           <Uri>[
             Uri.parse('https://world.openfoodfacts.org'),
             Uri.parse('https://world.openproductsfacts.org'),
           ];

  final http.Client _client;
  final Duration timeout;
  final List<Uri> _sources;

  /// Open Food Facts asks every application to identify itself.
  static const String userAgent =
      'BarcodeWizard/3.0.0 (https://github.com/enonymous1/flutter-barcode-wizard)';

  static const String _fields =
      'code,product_name,product_name_en,brands,quantity,'
      'image_front_url,image_url';

  @override
  Future<ProductItem> lookup(String barcode) async {
    final code = Barcode.normalized(barcode);
    if (!Barcode.isUsable(code)) {
      throw const InvalidBarcodeError();
    }
    LookupError? lastError;
    for (final source in _sources) {
      try {
        return await _lookupAt(source, code);
      } on LookupError catch (error) {
        // A miss at one source is not the end: the other source
        // covers a different slice of the barcode space (food vs
        // general products), so keep going and report the last
        // error only when every source has failed.
        lastError = error;
      }
    }
    throw lastError ?? const LookupNoDataError();
  }

  Future<ProductItem> _lookupAt(Uri source, String code) async {
    final uri = source.replace(
      pathSegments: <String>[
        ...source.pathSegments.where((segment) => segment.isNotEmpty),
        'api',
        'v2',
        'product',
        '$code.json',
      ],
      queryParameters: <String, String>{'fields': _fields},
    );
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const <String, String>{
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const LookupNetworkError();
    } on http.ClientException {
      throw const LookupNetworkError();
    }
    if (response.statusCode == 404) {
      throw const LookupHttpStatusError(404);
    }
    if (response.statusCode != 200) {
      throw LookupHttpStatusError(response.statusCode);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const LookupDecodingError();
    }
    if (decoded is! Map<String, dynamic>) {
      throw const LookupDecodingError();
    }
    // The v2 API reports "not found" as HTTP 200 with status 0
    // (and no product), not as an HTTP error.
    if (decoded['status'] != 1) {
      throw const LookupHttpStatusError(404);
    }
    final product = decoded['product'];
    if (product is! Map<String, dynamic>) {
      throw const LookupNoDataError();
    }
    return mapOpenFactsProduct(code, product);
  }

  /// Maps an Open Food/Products Facts `product` object onto
  /// [ProductItem]. Pure, so tests can drive it with fixture JSON.
  static ProductItem mapOpenFactsProduct(
    String code,
    Map<String, dynamic> product,
  ) {
    String text(String key) {
      final value = product[key];
      return value is String ? value.trim() : '';
    }

    final name = text('product_name');
    final englishName = text('product_name_en');
    final image = text('image_front_url');
    final fallbackImage = text('image_url');
    final chosenImage = image.isNotEmpty ? image : fallbackImage;
    return ProductItem(
      code: code,
      company: text('brands'),
      description: name.isNotEmpty ? name : englishName,
      imageUrl: chosenImage.isEmpty ? null : chosenImage,
      size: text('quantity'),
    );
  }
}

/// In-memory lookup for tests and previews. Records how many times
/// it was called, so tests can prove the scanner deduplicates
/// instead of firing one lookup per camera frame, as v1 did.
class FakeLookupService implements ProductLookupService {
  FakeLookupService({this.item, this.error});

  ProductItem? item;
  LookupError? error;
  int callCount = 0;

  @override
  Future<ProductItem> lookup(String barcode) async {
    callCount += 1;
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return item ?? ProductItem(code: Barcode.normalized(barcode));
  }
}
