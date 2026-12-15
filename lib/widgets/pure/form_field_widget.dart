import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// Builds a form field wrapper with optional read-only styling.
Widget myFormField({
  required String title,
  required Widget child,
  bool isReadOnly = false,
}) {
  return InputDecorator(
    decoration: myFormFieldDecoration(fieldName: title, isReadOnly: isReadOnly),
    child: child,
  );
}

/// Creates InputDecoration with optional read-only appearance.
InputDecoration myFormFieldDecoration({
  required String fieldName,
  required bool isReadOnly,
}) {
  return InputDecoration(
    labelText: fieldName,
    contentPadding: isReadOnly ? const EdgeInsets.symmetric(horizontal: SizeForPadding.large) : null,
    // some padding to match the Editable fields that have a border and padding
    border: const OutlineInputBorder(),
  );
}
