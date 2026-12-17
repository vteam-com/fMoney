import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/list/view_header_widget.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// A header wide enough for the scroll buttons beside the title.
const double _wide = 1100;

void main() {
  for (final double width in <double>[_wide, 360]) {
    testWidgets('the scroll buttons\' glass keeps its distance from the item count at $width wide', (
      WidgetTester tester,
    ) async {
      setTestWindowSize(tester, Size(width, 600));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ViewHeader(
              title: 'Transactions',
              itemCount: 3131,
              selectedItems: ValueNotifier<List<int>>(<int>[]),
              description: 'Details actions of your accounts.',
              onScrollToTop: () {},
              onScrollToSelection: () {},
              onScrollToBottom: () {},
            ),
          ),
        ),
      );

      final Rect count = tester.getRect(find.text('3,131'));
      final Rect glass = tester.getRect(find.byType(GlassGroup));
      if (glass.top < count.bottom) {
        // beside the title
        expect(glass.left - count.right, greaterThanOrEqualTo(SizeForPadding.large));
      } else {
        // under it, on a narrow header
        expect(width, lessThan(_wide));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
