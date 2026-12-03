import 'package:flutter/services.dart';

/// Keeps a person-name field in uppercase while the user types or pastes.
///
/// Does not trim, so a space between names can still be entered.
class UpperCasePersonNameFormatter extends TextInputFormatter {
  const UpperCasePersonNameFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) return newValue;
    return TextEditingValue(
      text: upper,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
