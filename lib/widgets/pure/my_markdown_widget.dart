import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The app's one Markdown text: selectable, sized to its content, and its links open in the browser.
class MyMarkdown extends StatelessWidget {
  /// Creates Markdown text showing [data], with paragraphs in [textColor] when given.
  const MyMarkdown(this.data, {this.textColor, super.key});

  /// The Markdown source.
  final String data;

  /// Color of the paragraphs, for text on a colored surface such as a chat bubble; null keeps the theme's.
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final Color? color = textColor;
    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: color == null ? null : MarkdownStyleSheet(p: TextStyle(color: color)),
      onTapLink: (String _, String? href, String _) {
        if (href != null) {
          launchUrl(Uri.parse(href));
        }
      },
    );
  }
}
