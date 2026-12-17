import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// The toolbar's search field: Apple's search field ([MyTextInput.search]) on a Liquid Glass capsule.
class FilterInput extends StatelessWidget {
  FilterInput({
    super.key,
    required this.hintText,
    required this.initialValue,
    required this.onChanged,
    required this.autoSubmitAfterSeconds,
  });

  late final Debouncer _debouncerForFilterText = Debouncer(
    Duration(seconds: autoSubmitAfterSeconds),
  );

  final int autoSubmitAfterSeconds;

  final String hintText;

  final String initialValue;

  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    // Apple's search field: a Liquid Glass capsule, the glass being the field's fill.
    return LiquidGlass(
      radius: SizeForRadius.capsule,
      child: _buildField(),
    );
  }

  /// Builds the borderless text field that sits on the glass.
  Widget _buildField() {
    return MyTextInput.search(
      initialValue: initialValue,
      border: false,
      hintText: hintText,
      onFieldSubmitted: (String text) {
        onChanged(text);
      },
      onChanged: (String text) {
        // optional auto submit
        if (autoSubmitAfterSeconds != -1) {
          _debouncerForFilterText.run(() {
            onChanged(text);
          });
        }
      },
    );
  }
}
