import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// A stateful widget for reveal content.
class RevealContent extends StatefulWidget {
  const RevealContent({
    required this.widgets,
    super.key,
    this.textForClipboard = '',
  });

  final String textForClipboard;
  final List<Widget> widgets;

  @override
  State<RevealContent> createState() => _RevealContentState();
}

/// State for reveal content.
class _RevealContentState extends State<RevealContent> {
  int _showItem = 0;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _toggleReveal,
      onLongPress: () {
        if (widget.textForClipboard.isNotEmpty) {
          copyToClipboardAndInformUser(context, widget.textForClipboard);
        }
      },
      child: widget.widgets[_showItem],
    );
  }

  /// Cycles to the next widget in [RevealContent.widgets] and wraps at the end.
  void _toggleReveal() {
    setState(() {
      _showItem++;
      if (_showItem >= widget.widgets.length) {
        _showItem = 0;
      }
    });
  }
}
