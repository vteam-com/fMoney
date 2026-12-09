import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';

const double _choiceMaxWidth = 400;

/// A stateless widget for wizard choice.
class WizardChoice extends StatelessWidget {
  const WizardChoice({
    super.key,
    required this.title,
    required this.description,
    required this.onPressed,
  });

  final String description;
  final void Function() onPressed;
  final String title;

  @override
  Widget build(BuildContext context) {
    // ignore: a11y_button - a large choice tile with a title, description and arrow, not an action label
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            SizeForRadius.normal,
          ), // Adjust the value to change the radius
        ),
      ),
      onPressed: () {
        onPressed();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _choiceMaxWidth),
        child: ListTile(
          title: Text(title),
          titleTextStyle: TextStyle(
            fontSize: SizeForText.large,
            color: getColorTheme(context).onSurface,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: SizeForPadding.medium),
            child: Text(description),
          ),
          trailing: const Icon(CupertinoIcons.forward),
        ),
      ),
    );
  }
}
