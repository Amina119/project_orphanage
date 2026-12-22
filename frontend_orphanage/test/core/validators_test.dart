import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/core/utils/validators.dart';

const nbsp = '\u202F';

TextEditingValue typed(TextInputFormatter f, String text) =>
    f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

void main() {
  group('amount', () {
    test('limits are 100 and 5 000 000 included', () {
      expect(Validators.amount(100), isNull);
      expect(Validators.amount(5000000), isNull);
      expect(Validators.amount(2500), isNull);
    });

    test('out of range or missing', () {
      expect(Validators.amount(99), contains('compris entre'));
      expect(Validators.amount(5000001), contains('compris entre'));
      expect(Validators.amount(0), isNotNull);
      expect(Validators.amount(null), AppStrings.amountRequired);
    });

    test('field formatting: digits only, thousands separated', () {
      final f = AmountInputFormatter();
      expect(typed(f, '5000').text, '5${nbsp}000');
      expect(typed(f, '12a3b4').text, '1${nbsp}234');
      expect(typed(f, '007').text, '7');
      expect(typed(f, '').text, '');
      expect(AmountInputFormatter.parse('5${nbsp}000'), 5000);
      expect(AmountInputFormatter.parse(''), isNull);
    });

    test('field refuses more than 7 digits', () {
      final f = AmountInputFormatter();
      const old = TextEditingValue(text: '5 000 000');
      final next = f.formatEditUpdate(
        old,
        const TextEditingValue(text: '50000000'),
      );
      expect(next, old);
    });
  });

  group('Cameroonian phone', () {
    test('normalize keeps the 9 national digits', () {
      expect(CameroonPhone.normalize('677 12 34 56'), '677123456');
      expect(CameroonPhone.normalize('+237 677-12-34-56'), '677123456');
      expect(CameroonPhone.normalize('237677123456'), '677123456');
      // A short number starting with 237 is not a country code.
      expect(CameroonPhone.normalize('2376'), '2376');
    });

    test('valid: 9 digits starting with 6', () {
      expect(CameroonPhone.isValid('677123456'), isTrue);
      expect(CameroonPhone.isValid('655000000'), isTrue);
      expect(CameroonPhone.isValid('777123456'), isFalse);
      expect(CameroonPhone.isValid('67712345'), isFalse);
      expect(CameroonPhone.isValid('6771234567'), isFalse);
    });

    test('validator messages', () {
      expect(Validators.phone('+237 677 12 34 56'), isNull);
      expect(Validators.phone(''), AppStrings.phoneRequired);
      expect(Validators.phone('777 12 34 56'), AppStrings.phoneInvalid);
    });

    test('format while typing: 6XX XX XX XX', () {
      expect(CameroonPhone.format('6'), '6');
      expect(CameroonPhone.format('6771'), '677 1');
      expect(CameroonPhone.format('6771234'), '677 12 34');
      expect(CameroonPhone.format('677123456'), '677 12 34 56');
    });

    test('input formatter: digits only, max 9, pasted +237 removed', () {
      final f = CameroonPhoneInputFormatter();
      expect(typed(f, '677123456789').text, '677 12 34 56');
      expect(typed(f, '+237 677123456').text, '677 12 34 56');
      expect(typed(f, '6a7b7').text, '677');
    });

    test('mask hides the middle digits', () {
      expect(CameroonPhone.mask('677123445'), '6XX XX XX 45');
    });
  });

  group('donor name (same rules as the API)', () {
    test('valid names', () {
      for (final name in [
        'Awa',
        'Aïssatou Bello',
        'Jean-Paul',
        "N'Diaye",
        'Éloïse  Mbarga ', // extra spaces are cleaned
        'Ab',
      ]) {
        expect(Validators.donorName(name), isNull, reason: name);
      }
    });

    test('invalid names', () {
      expect(Validators.donorName('   '), AppStrings.nameRequired);
      expect(Validators.donorName('A'), AppStrings.nameLength);
      expect(Validators.donorName('x' * 41), AppStrings.nameLength);
      expect(Validators.donorName('Awa123'), AppStrings.nameCharacters);
      expect(Validators.donorName('<script>'), AppStrings.nameCharacters);
      expect(Validators.donorName("-- ''"), AppStrings.nameCharacters);
    });

    test('cleanName trims and collapses spaces', () {
      expect(Validators.cleanName('  Awa   Bello '), 'Awa Bello');
    });
  });

  test('meals: 1 meal = 500 FCFA, whole meals only', () {
    expect(mealsFor(500), 1);
    expect(mealsFor(1000), 2);
    expect(mealsFor(2499), 4);
    expect(mealsFor(100), 0);
    expect(mealsFor(0), 0);
  });
}
