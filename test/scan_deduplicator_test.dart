import 'package:barcode_wizard/core/scan_deduplicator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Scan deduplication', () {
    final start = DateTime(2026, 12, 15, 12);

    test('first scan of a code is accepted', () {
      final gate = ScanDeduplicator();
      expect(gate.shouldAccept('012345678905', at: start), isTrue);
    });

    test('repeats of the same code inside the window are suppressed', () {
      final gate = ScanDeduplicator();
      expect(gate.shouldAccept('012345678905', at: start), isTrue);
      expect(
        gate.shouldAccept(
          '012345678905',
          at: start.add(const Duration(seconds: 1)),
        ),
        isFalse,
      );
      expect(
        gate.shouldAccept(
          '012345678905',
          at: start.add(const Duration(milliseconds: 1900)),
        ),
        isFalse,
      );
    });

    test('a different code is always accepted immediately', () {
      final gate = ScanDeduplicator();
      expect(gate.shouldAccept('012345678905', at: start), isTrue);
      expect(gate.shouldAccept('999999999999', at: start), isTrue);
    });

    test('the same code is accepted again after the window passes', () {
      final gate = ScanDeduplicator();
      expect(gate.shouldAccept('012345678905', at: start), isTrue);
      expect(
        gate.shouldAccept(
          '012345678905',
          at: start.add(const Duration(milliseconds: 2100)),
        ),
        isTrue,
      );
    });
  });
}
