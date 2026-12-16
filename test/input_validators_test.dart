import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/core/validation/input_validators.dart';

void main() {
  group('InputValidators.account', () {
    test('rejects empty and short values', () {
      expect(InputValidators.account(''), isNotNull);
      expect(InputValidators.account('ab'), isNotNull);
    });

    test('accepts a valid account identifier', () {
      expect(InputValidators.account('starjoy_user'), isNull);
    });
  });

  group('InputValidators.password', () {
    test('requires at least eight characters', () {
      expect(InputValidators.password('1234567'), isNotNull);
      expect(InputValidators.password('12345678'), isNull);
    });
  });

  group('InputValidators.displayName', () {
    test('enforces the display name length', () {
      expect(InputValidators.displayName('A'), isNotNull);
      expect(InputValidators.displayName('星樂玩家'), isNull);
      expect(InputValidators.displayName(List.filled(25, 'A').join()), isNotNull);
    });
  });
}
