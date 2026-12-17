import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/dividend_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/services/stock_cache_lookup_service.dart';
import 'package:money/views/panels/charts/stock_chart.dart';
import 'package:money/widgets/charts/chart_event_model.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// Answers a mocked HTTP request.
typedef _Handler = Future<http.Response> Function(http.Request request);

/// Builds a TwelveData time series answer whose daily closes are [closeByDate] (date as yyyy-mm-dd).
String _timeSeries(Map<String, String> closeByDate) => jsonEncode(<String, Object>{
  'meta': <String, String>{'interval': '1day', 'currency': 'USD'},
  'values': <Map<String, String>>[
    for (final MapEntry<String, String> entry in closeByDate.entries)
      <String, String>{'datetime': entry.key, 'close': entry.value},
  ],
  'status': 'ok',
});

/// Builds the body TwelveData answers with HTTP 200 when a request fails with [code].
String _twelveDataError(int code, String message) =>
    jsonEncode(<String, Object>{'code': code, 'message': message, 'status': 'error'});

/// Yahoo Finance chart answer listing one 4-for-1 split on 2020-08-31.
final String _yahooSplits = jsonEncode(<String, Object>{
  'chart': <String, Object>{
    'result': <Object>[
      <String, Object>{
        'events': <String, Object>{
          'splits': <String, Object>{
            '1598880600': <String, Object>{'date': 1598880600, 'numerator': 4, 'denominator': 1, 'splitRatio': '4:1'},
          },
        },
      },
    ],
  },
});

/// TwelveData splits answer listing one 4-for-1 split on 2020-08-31.
final String _twelveDataSplits = jsonEncode(<String, Object>{
  'meta': <String, String>{'symbol': 'ACME'},
  'splits': <Map<String, Object>>[
    <String, Object>{'date': '2020-08-31', 'description': '4-for-1 split', 'from_factor': 4, 'to_factor': 1},
  ],
});

/// Routes mocked requests by API: [timeSeries] for prices, [twelveDataSplits] and [yahooSplits] for splits.
_Handler _route({_Handler? timeSeries, _Handler? twelveDataSplits, _Handler? yahooSplits}) {
  /// Fails the test for a request no handler was given for.
  Future<http.Response> unexpected(http.Request request) async => fail('Unexpected request ${request.url}');
  return (http.Request request) {
    if (request.url.path.endsWith('/time_series')) {
      return (timeSeries ?? unexpected)(request);
    }
    if (request.url.path.endsWith('/splits')) {
      return (twelveDataSplits ?? unexpected)(request);
    }
    return (yahooSplits ?? unexpected)(request);
  };
}

/// Runs [body] with every top-level `http` call answered by [handler], recording each request in [requests].
Future<void> _withBackend(List<Uri> requests, _Handler handler, Future<void> Function() body) {
  return http.runWithClient<Future<void>>(
    body,
    () => MockClient((http.Request request) {
      requests.add(request.url);
      return handler(request);
    }),
  );
}

/// The chart of [symbol] with no splits, dividends or holdings activities, keyed by [key].
StockChartWidget _chart(String symbol, {Key? key}) => StockChartWidget(
  key: key,
  symbol: symbol,
  splits: const <StockSplit>[],
  dividends: const <Dividend>[],
  holdingsActivities: <ChartEvent>[],
);

/// Pumps [page] in the test app, [width] wide, and lets the downloads complete.
Future<void> _pump(WidgetTester tester, AppServices services, Widget page, {double width = 1100}) async {
  await pumpTestApp(tester, services, page, size: Size(width, testWindowSize.height));
}

/// The refresh price button.
Finder get _refreshButton => find.byTooltip(AppL10n.tr(AppTranslationKeys.refreshPrice));

/// The painters of the split, activity and dividend overlays drawn over the chart.
List<CustomPainter> _overlayPainters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.byWidgetPredicate((Widget widget) => widget is CustomPaint && widget.size == Size.infinite),
    )
    .map((CustomPaint paint) => paint.painter!)
    .toList();

void main() {
  late AppServices services;
  late Security security;
  late List<Uri> requests;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{settingKeyStockApiKey: 'test-key'});
    services = createTestServices();
    await services.preferenceController.init();
    requests = <Uri>[];
  });

  tearDown(() => disposeTestServices(services));

  /// Adds the security [symbol] the chart looks up.
  void addSecurity(String symbol) => security = createTestSecurity(symbol);

  /// The splits of the security under test, as "numerator:denominator".
  List<String> splitsOfSecurity() => Data().stockSplits
      .iterableList()
      .where((StockSplit split) => split.fieldSecurity.value == security.uniqueId)
      .map((StockSplit split) => '${split.fieldNumerator.value}:${split.fieldDenominator.value}')
      .toList();

  testWidgets('downloads the price history and shows the latest price, wide and narrow', (WidgetTester tester) async {
    for (final double width in <double>[1100, 360]) {
      resetTestData();
      requests.clear();
      final String symbol = width > 400 ? 'WIDE' : 'NARROW';
      addSecurity(symbol);
      await _withBackend(
        requests,
        _route(
          timeSeries: (_) async =>
              http.Response(_timeSeries(<String, String>{'2024-01-02': '10.00', '2024-01-03': '12.25'}), 200),
        ),
        () => _pump(tester, services, _chart(symbol, key: ValueKey<String>(symbol)), width: width),
      );

      expect(requests.single.queryParameters['symbol'], symbol.toLowerCase());
      expect(find.textContaining('$symbol \$12.25'), findsOneWidget, reason: 'width $width');
      expect(_refreshButton, findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('asks for an API key when the service rejects the stored one', (WidgetTester tester) async {
    addSecurity('BADKEY');
    await _withBackend(
      requests,
      _route(timeSeries: (_) async => http.Response(_twelveDataError(401, 'apikey parameter is incorrect'), 200)),
      () => _pump(tester, services, _chart('BADKEY'), width: 360),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.setApiKey)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the body of a failed price request as an error', (WidgetTester tester) async {
    addSecurity('DOWN');
    late StockPriceHistoryCache result;
    await _withBackend(requests, _route(timeSeries: (_) async => http.Response('Service unavailable', 503)), () async {
      await _pump(tester, services, const SizedBox());
      result = await loadFromBackendAndSaveToCache('DOWN');
      await tester.pumpAndSettle();
    });

    expect(result.status, StockLookupStatus.error);
    expect(find.text('Service unavailable'), findsOneWidget);
    expect(services.preferenceController.getString('stock-down'), isEmpty);
    await dismissSnackBars(tester);
  });

  testWidgets('shows no data for a symbol the service does not know', (WidgetTester tester) async {
    addSecurity('NOPE');
    await _withBackend(
      requests,
      _route(timeSeries: (_) async => http.Response(_twelveDataError(404, 'symbol not found: NOPE'), 200)),
      () => _pump(tester, services, _chart('NOPE')),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.noDataToDisplay)), findsOneWidget);
    expect(services.preferenceController.getString('stock-nope'), 'invalid-symbol');
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh downloads the latest price and the Yahoo splits, and a new chart reuses that price', (
    WidgetTester tester,
  ) async {
    addSecurity('RFR');
    final Completer<void> refreshAnswer = Completer<void>();
    await _withBackend(
      requests,
      _route(
        timeSeries: (_) async {
          if (requests.length == 1) {
            return http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25'}), 200);
          }
          await refreshAnswer.future;
          return http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25', '2024-01-04': '15.50'}), 200);
        },
        yahooSplits: (http.Request request) async {
          expect(request.url.queryParameters['events'], 'splits');
          return http.Response(_yahooSplits, 200);
        },
      ),
      () async {
        await _pump(tester, services, _chart('RFR'), width: 360);
        expect(find.textContaining('RFR \$12.25'), findsOneWidget);

        await tester.tap(_refreshButton);
        await tester.pump();
        expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
        expect(_refreshButton, findsNothing);

        refreshAnswer.complete();
        await tester.pumpAndSettle();
      },
    );

    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.textContaining('RFR \$15.50'), findsOneWidget);
    expect(splitsOfSecurity(), <String>['4:1']);
    expect(security.fieldPrice.value.asDouble(), 15.5);
    expect(tester.takeException(), isNull);

    // A new chart of the same symbol shows the refreshed price without downloading again.
    requests.clear();
    await _withBackend(requests, _route(), () async {
      await _pump(tester, services, const SizedBox());
      await _pump(tester, services, _chart('RFR', key: const ValueKey<String>('again')));
    });
    expect(requests, isEmpty);
    expect(find.textContaining('RFR \$15.50'), findsOneWidget);
  });

  testWidgets('a failed refresh brings the refresh button back', (WidgetTester tester) async {
    addSecurity('FAIL');
    await _withBackend(
      requests,
      _route(
        timeSeries: (_) async {
          if (requests.length == 1) {
            return http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25'}), 200);
          }
          throw http.ClientException('Connection failed');
        },
      ),
      () async {
        await _pump(tester, services, _chart('FAIL'));
        await tester.tap(_refreshButton);
        await tester.pumpAndSettle();
      },
    );

    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(_refreshButton, findsOneWidget);
    expect(find.textContaining('FAIL \$12.25'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh skips the Yahoo splits of a security deleted meanwhile', (WidgetTester tester) async {
    addSecurity('GONE');
    await _withBackend(
      requests,
      _route(
        timeSeries: (_) async => http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25'}), 200),
        yahooSplits: (_) async {
          Data().securities.deleteItem(security);
          return http.Response(_yahooSplits, 200);
        },
      ),
      () async {
        await _pump(tester, services, _chart('GONE'));
        await tester.tap(_refreshButton);
        await tester.pumpAndSettle();
      },
    );

    expect(requests.last.host, 'query1.finance.yahoo.com');
    expect(splitsOfSecurity(), isEmpty);
    expect(_refreshButton, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('refresh with TwelveData splits', () {
    /// Pumps the chart of [symbol], refreshes it with TwelveData answering the splits request with [splits].
    Future<void> refreshWithTwelveData(WidgetTester tester, String symbol, http.Response splits) async {
      addSecurity(symbol);
      services.preferenceController.useYahooStock = false;
      await _withBackend(
        requests,
        _route(
          timeSeries: (_) async => http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25'}), 200),
          twelveDataSplits: (http.Request request) async {
            expect(request.url.queryParameters['symbol'], symbol);
            expect(request.url.queryParameters['apikey'], 'test-key');
            return splits;
          },
        ),
        () async {
          await _pump(tester, services, _chart(symbol));
          await tester.tap(_refreshButton);
          await tester.pumpAndSettle();
        },
      );
      expect(requests.last.path, endsWith('/splits'));
    }

    testWidgets('adds the downloaded splits', (WidgetTester tester) async {
      await refreshWithTwelveData(tester, 'TDOK', http.Response(_twelveDataSplits, 200));

      expect(splitsOfSecurity(), <String>['4:1']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the error the service reports', (WidgetTester tester) async {
      await refreshWithTwelveData(tester, 'TDKEY', http.Response(_twelveDataError(401, 'apikey is incorrect'), 200));

      expect(find.text('apikey is incorrect'), findsOneWidget);
      expect(splitsOfSecurity(), isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('shows an error for an unexpected payload', (WidgetTester tester) async {
      await refreshWithTwelveData(tester, 'TDBAD', http.Response('{"splits": "none"}', 200));

      expect(find.textContaining('is not a subtype'), findsOneWidget);
      expect(splitsOfSecurity(), isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('adds nothing when the request fails', (WidgetTester tester) async {
      await refreshWithTwelveData(tester, 'TDDOWN', http.Response('Service unavailable', 503));

      expect(splitsOfSecurity(), isEmpty);
      expect(_refreshButton, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('overlays repaint when the theme changes', (WidgetTester tester) async {
    addSecurity('THM');
    const MoneyThemeData otherTheme = MoneyThemeData(
      success: Colors.teal,
      warning: Colors.amber,
      error: Colors.red,
      disabled: Colors.black,
      quantityPositive: Colors.blue,
      quantityNegative: Colors.orange,
      info: Colors.purple,
    );

    /// The chart under a theme whose money colors are [colors].
    Widget themed(MoneyThemeData colors) => Builder(
      builder: (BuildContext context) => Theme(
        data: Theme.of(context).copyWith(extensions: <ThemeExtension<dynamic>>[colors]),
        child: _chart('THM'),
      ),
    );

    await _withBackend(
      requests,
      _route(timeSeries: (_) async => http.Response(_timeSeries(<String, String>{'2024-01-03': '12.25'}), 200)),
      () => _pump(tester, services, themed(testMoneyTheme)),
    );
    final List<CustomPainter> before = _overlayPainters(tester);
    expect(before, hasLength(3));

    await _pump(tester, services, themed(otherTheme));
    final List<CustomPainter> after = _overlayPainters(tester);
    expect(after, hasLength(3));

    for (int index = 0; index < before.length; index++) {
      expect(before[index].shouldRepaint(before[index]), isFalse, reason: '${before[index].runtimeType} same theme');
      expect(after[index].shouldRepaint(before[index]), isTrue, reason: '${after[index].runtimeType} new theme');
      // a painter of another kind always repaints
      expect(after[index].shouldRepaint(after[(index + 1) % after.length]), isTrue);
    }
    expect(tester.takeException(), isNull);
  });
}
