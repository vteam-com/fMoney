import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

const double _flagHeight = 10;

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
            if (flagId.isNotEmpty)
              Image.asset('assets/flags/$flagId.png', height: _flagHeight, excludeFromSemantics: true),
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
