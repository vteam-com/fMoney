import 'package:material_ui/material_ui.dart';

const double _defaultIconSize = 18;

/// A stateful widget for my icon button.
class MyIconButton extends StatefulWidget {
  const MyIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.hoverColor,
    this.tooltip = '',
    this.size = _defaultIconSize,
  });

  final Color? hoverColor;
  final IconData icon;
  final VoidCallback onPressed;
  final double size;
  final String tooltip;

  @override
  State<MyIconButton> createState() => _MyIconButtonState();
}

/// State for my icon button.
class _MyIconButtonState extends State<MyIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          size: widget.size,
          widget.icon,
          color: _isHovered ? widget.hoverColor : null,
        ),
        onPressed: widget.onPressed,
        tooltip: widget.tooltip.isEmpty ? null : widget.tooltip,
      ),
    );
  }
}
