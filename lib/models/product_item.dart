import 'dart:convert';

/// One scanned product. Ported from the Swift v2 `ProductItem`:
/// every field except [code] is optional in the wire format, and a
/// record missing any of them still decodes instead of failing the
/// whole lookup.
///
/// The wire keys stay snake_case (`img_url`) so payloads written by
/// earlier versions decode unchanged. Dart-side code uses
/// [imageUrl]. [id] is the barcode itself, which is also the
/// Firestore document ID, so an item's identity is stable across
/// the list, the detail screen, and the cloud store.
class ProductItem {
  const ProductItem({
    required this.code,
    this.company = '',
    this.description = '',
    this.imageUrl,
    this.size = '',
  });

  final String code;
  final String company;
  final String description;
  final String? imageUrl;
  final String size;

  String get id => code;

  /// A record created because a lookup found nothing: only the
  /// barcode is known, and the detail screen opens in edit mode so
  /// the user can fill the rest in by hand.
  bool get isPlaceholder =>
      company.isEmpty &&
      description.isEmpty &&
      size.isEmpty &&
      (imageUrl ?? '').isEmpty;

  /// What the list row shows first: the description when there is
  /// one, otherwise the barcode, so a row is never blank.
  String get displayTitle => description.isEmpty ? code : description;

  ProductItem copyWith({
    String? company,
    String? description,
    String? imageUrl,
    String? size,
  }) {
    return ProductItem(
      code: code,
      company: company ?? this.company,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      size: size ?? this.size,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'code': code,
      'company': company,
      'description': description,
      if (imageUrl != null) 'img_url': imageUrl,
      'size': size,
    };
  }

  /// Tolerant decode: missing optional fields become empty values.
  /// A record without a usable `code` throws [FormatException],
  /// matching the Swift decoder, which required `code`.
  factory ProductItem.fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    if (code is! String || code.isEmpty) {
      throw const FormatException('ProductItem JSON has no code');
    }
    String text(String key) {
      final value = json[key];
      return value is String ? value : '';
    }

    final image = json['img_url'];
    return ProductItem(
      code: code,
      company: text('company'),
      description: text('description'),
      imageUrl: image is String && image.isNotEmpty ? image : null,
      size: text('size'),
    );
  }

  /// Decodes a JSON payload the same way the app decodes stored
  /// items. Kept as a pure function so tests can exercise decoding
  /// without any I/O.
  static ProductItem decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('ProductItem JSON is not an object');
    }
    return ProductItem.fromJson(decoded);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductItem &&
        other.code == code &&
        other.company == company &&
        other.description == description &&
        other.imageUrl == imageUrl &&
        other.size == size;
  }

  @override
  int get hashCode => Object.hash(code, company, description, imageUrl, size);

  @override
  String toString() => 'ProductItem($code, $displayTitle)';
}
