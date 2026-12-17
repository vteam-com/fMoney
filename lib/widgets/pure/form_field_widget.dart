import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// Room above and below the text of a medium Apple button (CupertinoButtonSize.medium).
const double _controlVerticalPadding = 10;

/// Room around the text inside every form control (a text field, a pop-up button): a medium button's height, so a
/// form's fields, pop-up buttons and buttons are one height, with the text lined up under the captions.
const EdgeInsets formControlPadding = EdgeInsets.symmetric(
  horizontal: SizeForPadding.large,
  vertical: _controlVerticalPadding,
);

/// Returns [child], a form control (a text field, a pop-up button, a picker), under its caption [title]: the app's
/// one caption convention for every form control, small secondary-label text above the control, lined up with the
/// text inside it, as Apple's forms caption their fields. [detail] follows the caption in the same style, such as a
/// count of lines; [fillHeight] stretches [child] over the height left below the caption, such as a multi-line field
/// filling its box.
Widget myFormField({required String title, required Widget child, String? detail, bool fillHeight = false}) =>
    _CaptionedControl(title: title, detail: detail, fillHeight: fillHeight, child: child);

/// A form control under its caption; see [myFormField].
class _CaptionedControl extends StatelessWidget {
  const _CaptionedControl({required this.title, required this.child, required this.detail, required this.fillHeight});

  /// The control.
  final Widget child;

  /// Text following the caption, or null.
  final String? detail;

  /// Whether [child] fills the height left below the caption.
  final bool fillHeight;

  /// The caption above the control.
  final String title;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = TextStyle(
      fontSize: SizeForText.small,
      color: CupertinoColors.secondaryLabel.resolveFrom(context),
    );
    final String? detail = this.detail;
    return Column(
      mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: fillHeight ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          // lined up with the text inside the control below
          padding: EdgeInsets.only(left: formControlPadding.left, bottom: SizeForPadding.nano),
          child: detail == null
              ? Text(title, style: style)
              : Wrap(
                  spacing: SizeForPadding.normal,
                  children: <Widget>[
                    Text(title, style: style),
                    Text(detail, style: style),
                  ],
                ),
        ),
        if (fillHeight) Expanded(child: child) else child,
      ],
    );
  }
}
