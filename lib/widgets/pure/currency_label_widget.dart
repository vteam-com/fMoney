import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

const double _flagHeight = 10;

/// Flag of the country [flagId] names (a lowercase ISO 3166 code), [height] tall; decorative, so screen readers skip
/// it.
Widget currencyFlag(String flagId, {double height = _flagHeight}) =>
    Image.asset('assets/flags/$flagId.png', height: height, excludeFromSemantics: true);

/// A stateless widget for currency label.
class CurrencyLabel extends StatelessWidget {
  const CurrencyLabel({
    required this.threeLetterCurrencySymbol,
    required this.flagId,
    super.key,
  });

  final String flagId;

  final String threeLetterCurrencySymbol;

  @override
  Widget build(BuildContext context) {
    return scaleDown(
      Semantics(
        label: threeLetterCurrencySymbol,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(threeLetterCurrencySymbol),
            gapMedium(),
            if (flagId.isNotEmpty) currencyFlag(flagId),
          ],
        ),
      ),
    );
  }

  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.debug}) {
    return '$threeLetterCurrencySymbol:$flagId';
  }
}
