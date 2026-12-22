import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../strings/app_strings.dart';
import 'formatters.dart';

/// Client-side checks that mirror the API's rules, so the donor sees
/// mistakes before anything is sent. The API still validates everything:
/// these only make the form friendlier.
abstract final class Validators {
  /// Error message, or null when [amount] is a valid donation.
  static String? amount(int? amount) {
    if (amount == null) return AppStrings.amountRequired;
    if (amount < AppConfig.minDonation || amount > AppConfig.maxDonation) {
      return AppStrings.amountRange(
        formatFcfa(AppConfig.minDonation),
        formatFcfa(AppConfig.maxDonation),
      );
    }
    return null;
  }

  /// Error message, or null for a valid Cameroonian mobile number
  /// (9 digits starting with 6, with or without +237).
  static String? phone(String input) {
    final digits = CameroonPhone.normalize(input);
    if (digits.isEmpty) return AppStrings.phoneRequired;
    if (!CameroonPhone.isValid(digits)) return AppStrings.phoneInvalid;
    return null;
  }

  /// Letters (accents included), spaces, hyphens and apostrophes.
  static final RegExp _nameChars = RegExp(r"^[\p{L} '’-]+$", unicode: true);
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);

  /// Error message, or null for a valid public donor name (2–40 characters,
  /// counted after trimming and collapsing spaces, like the API).
  static String? donorName(String input) {
    final name = cleanName(input);
    if (name.isEmpty) return AppStrings.nameRequired;
    if (name.length < 2 || name.length > 40) return AppStrings.nameLength;
    if (!_nameChars.hasMatch(name) || !_letter.hasMatch(name)) {
      return AppStrings.nameCharacters;
    }
    return null;
  }

  /// "  Awa   Bello " → "Awa Bello".
  static String cleanName(String input) =>
      input.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).join(' ');
}

/// Number of whole meals an amount pays for: 2 000 FCFA → 4.
int mealsFor(int amount) => amount <= 0 ? 0 : amount ~/ AppConfig.mealPriceFcfa;

/// Cameroonian mobile numbers.
abstract final class CameroonPhone {
  static final RegExp _valid = RegExp(r'^6\d{8}$');

  /// Keeps only the 9 national digits: "+237 677-12 34 56" → "677123456".
  /// The country code is removed only when a full number follows it.
  static String normalize(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 9 && digits.startsWith('237')) {
      digits = digits.substring(3);
    }
    return digits;
  }

  static bool isValid(String digits) => _valid.hasMatch(digits);

  /// Groups digits as typed: "6771234" → "677 12 34", full: "677 12 34 56".
  static String format(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 3 || i == 5 || i == 7) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// Hides the middle of the number for the summary: "6XX XX XX 56".
  static String mask(String digits) {
    if (digits.length != 9) return format(digits);
    return '${digits[0]}XX XX XX ${digits.substring(7)}';
  }
}

/// Phone field: digits only (max 9), shown as "677 12 34 56".
/// A pasted "+237 6..." number is accepted and its prefix removed.
class CameroonPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = CameroonPhone.normalize(newValue.text);
    if (digits.length > 9) digits = digits.substring(0, 9);
    final text = CameroonPhone.format(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Amount field: digits only (max 7), shown with thousands separators
/// ("5 000"). The " FCFA" suffix is shown by the field decoration.
class AmountInputFormatter extends TextInputFormatter {
  static const int maxDigits = 7; // 5 000 000

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : formatThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// "5 000" → 5000; "" → null.
  static int? parse(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }
}
