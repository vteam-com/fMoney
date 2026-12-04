import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/views/screens/splash_screen.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

void main() {
  testWidgets('SplashScreen displays title and progress indicator', (
    WidgetTester tester,
  ) async {
    // Arrange: Build the SplashScreen widget.
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));

    // Act: Trigger a frame.
    // await tester.pumpAndSettle();

    // Assert: Verify the title text is displayed.
    expect(find.text('fMoney'), findsOneWidget);

    // Assert: Verify the WorkingIndicator is displayed.
    expect(find.byType(WorkingIndicator), findsOneWidget);
  });
}
