import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';

/// Pumps [markdown] on a page and returns its [MarkdownBody].
Future<MarkdownBody> _pump(WidgetTester tester, MyMarkdown markdown) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: markdown)));
  return tester.widget<MarkdownBody>(find.byType(MarkdownBody));
}

void main() {
  testWidgets('text is selectable and links can be opened', (WidgetTester tester) async {
    final MarkdownBody body = await _pump(tester, const MyMarkdown('See [the site](https://example.com)'));

    expect(body.selectable, isTrue);
    expect(body.onTapLink, isNotNull);
  });

  testWidgets('a text color styles the paragraphs; without one the theme applies', (WidgetTester tester) async {
    expect((await _pump(tester, const MyMarkdown('Hi', textColor: Colors.red))).styleSheet?.p?.color, Colors.red);
    expect((await _pump(tester, const MyMarkdown('Hi'))).styleSheet, isNull);
  });
}
