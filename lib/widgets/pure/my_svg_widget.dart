import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// A stateless widget for my svg.
class MySvg extends StatelessWidget {
  const MySvg({
    required this.assetName,
    required this.size,
    required this.color,
    super.key,
  });

  final String assetName;

  final Color color;

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/$assetName',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      // Decorative: every use sits next to text that says the same thing.
      excludeFromSemantics: true,
    );
  }
}
