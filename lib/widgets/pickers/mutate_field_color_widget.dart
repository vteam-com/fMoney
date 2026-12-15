import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pickers/color_picker.dart';
import 'package:money/widgets/pure/circle_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

const double _colorSwatchSizeLarge = 40.0;

/// A stateful widget for mutate field color.
class MutateFieldColor extends StatefulWidget {
  const MutateFieldColor({
    required this.colorAsHex,
    required this.onEdited,
    super.key,
  });

  final String colorAsHex;
  final void Function(String) onEdited;

  @override
  State<MutateFieldColor> createState() => _MutateFieldColorState();
}

class _MutateFieldColorState extends State<MutateFieldColor> {
  late TextEditingController controllerForText = TextEditingController(
    text: widget.colorAsHex,
  );

  /// Releases the text controller owned by this state.
  @override
  void dispose() {
    controllerForText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    late Color color = getColorFromString(controllerForText.text);
    // The hex code and its swatch on one line, the sliders below across the whole width, so they stay usable in a
    // narrow column.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SizeForPadding.normal,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: MyTextInput(
                controller: controllerForText,
                onChanged: (String colorText) {
                  setState(() {
                    color = getColorFromString(colorText);
                    widget.onEdited(controllerForText.text);
                  });
                },
              ),
            ),
            gapHuge(),
            MyCircle(colorFill: color, size: _colorSwatchSizeLarge),
          ],
        ),
        ColorPicker(
          color: color,
          onColorChanged: (Color color) {
            setState(() {
              controllerForText.text = colorToHexString(
                color,
                includeAlpha: false,
              );
              widget.onEdited(controllerForText.text);
            });
          },
        ),
      ],
    );
  }
}
