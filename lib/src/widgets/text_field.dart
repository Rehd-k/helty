import 'package:flutter/material.dart';

import '../core/utils/person_name_input.dart';

/// Text field that follows the global [InputDecorationTheme].
class BuildModernTextField extends StatelessWidget {
  final ColorScheme colorScheme;
  final String label;
  final String hint;
  final bool isNumber;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool personName;

  const BuildModernTextField({
    super.key,
    required this.colorScheme,
    required this.label,
    required this.hint,
    required this.isNumber,
    required this.controller,
    this.keyboardType,
    this.personName = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      textCapitalization: personName
          ? TextCapitalization.characters
          : TextCapitalization.none,
      inputFormatters: personName
          ? const [UpperCasePersonNameFormatter()]
          : null,
      keyboardType:
          keyboardType ??
          (isNumber ? TextInputType.number : TextInputType.text),
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
      ),
    );
  }
}
