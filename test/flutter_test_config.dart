import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:money/helpers/misc_helpers.dart';

/// Silences all log output during tests.
class _SilentFilter extends LogFilter {
  @override
  bool shouldLog(LogEvent event) => false;
}

/// Configures the test environment before any test suite runs.
///
/// Replaces the global [logger] with a silent instance so that expected
/// warning/debug log calls inside production code do not pollute test output.
/// Real issues still surface through exceptions and test assertions.
///
/// Makes a tap that would not hit the widget it targets fail the test instead of printing a warning: such a test
/// can pass while tapping something else.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  logger = Logger(filter: _SilentFilter());
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
