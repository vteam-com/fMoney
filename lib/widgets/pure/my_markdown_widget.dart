import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The app's one Markdown text: selectable, sized to its content, and its links open in the browser.
class MyMarkdown extends StatelessWidget {
  /// Creates Markdown text showing [data], with paragraphs in [textColor] when given, parsed with the extra
  /// [inlineSyntaxes], and its links opened by [onTapLink] first.
  const MyMarkdown(this.data, {this.textColor, this.inlineSyntaxes, this.onTapLink, super.key});

  /// The Markdown source.
  final String data;

  /// Extra inline syntaxes, such as one that turns names into links; null keeps the standard ones only.
  final List<md.InlineSyntax>? inlineSyntaxes;

  /// Opens a tapped link, given its text and target, and returns true when it did; any other link opens in the
  /// browser.
  final bool Function(String text, String href)? onTapLink;

  /// Color of the paragraphs, for text on a colored surface such as a chat bubble; null keeps the theme's.
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final Color? color = textColor;
    return MarkdownBody(
      data: data,
      selectable: true,
      inlineSyntaxes: inlineSyntaxes,
      styleSheet: color == null ? null : MarkdownStyleSheet(p: TextStyle(color: color)),
      onTapLink: (String text, String? href, String _) {
        if (href != null && !(onTapLink?.call(text, href) ?? false)) {
          launchUrl(Uri.parse(href));
        }
      },
    );
  }
}
