import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('Gstin', () {
    test('validates the official mod-36 check digit', () {
      expect(Gstin.computeCheckDigit('27AAACR5055K1Z'), '7');
      final gstin = Gstin.parse('27aaacr5055k1z7');
      expect(gstin.value, '27AAACR5055K1Z7');
      expect(gstin.stateCode, '27');
      expect(gstin.pan, 'AAACR5055K');
      expect(Gstin.isValid(gstin.value), isTrue);
    });

    test('rejects a wrong check digit', () {
      expect(Gstin.isValid('27AAACR5055K1Z8'), isFalse);
      expect(Gstin.tryParse('27AAACR5055K1Z3'), isNull);
    });

    test('rejects invalid shape and state codes', () {
      expect(Gstin.isValid('27AAACR5055K1ZV'), isFalse);
      expect(Gstin.isValid('39AAACR5055K1Z7'), isFalse);
      expect(Gstin.isValid('27AAACR505K1Z7'), isFalse);
      expect(() => Gstin.parse('short'), throwsFormatException);
    });
  });
}
