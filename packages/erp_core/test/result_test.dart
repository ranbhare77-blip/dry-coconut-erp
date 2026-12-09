import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  test('Ok folds to the success branch', () {
    const Result<int> result = Ok<int>(7);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull, 7);
    expect(result.failureOrNull, isNull);
    expect(result.fold(onOk: (value) => value * 2, onError: (_) => -1), 14);
  });

  test('Err carries a typed failure', () {
    const Result<int> result = Err<int>(
      ValidationFailure('Amount must be positive'),
    );
    expect(result.isOk, isFalse);
    expect(result.valueOrNull, isNull);
    expect(result.failureOrNull, isA<ValidationFailure>());
    expect(
      result.fold(onOk: (_) => 'ok', onError: (failure) => failure.code),
      'validation_failed',
    );
  });
}
