import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/box_widget.dart';

const double _boxWidth = 300;

/// A stateless widget for box with scrolling content.
class BoxWithScrollingContent extends StatelessWidget {
  const BoxWithScrollingContent({
    super.key,
    required this.children,
    this.height,
  });

  final List<Widget> children;
  final double? height;

  @override
  Widget build(BuildContext context) => Box(
    color: getColorTheme(context).surface,
    width: _boxWidth,
    height: height,
    // height: 300,
    margin: SizeForPadding.normal,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}
