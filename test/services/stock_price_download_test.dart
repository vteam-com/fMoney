import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money/data/models/stock_date_price_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/presentation/services/stock_cache_lookup_service.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// TwelveData time series answer for a symbol, with 2024-01-03 listed twice (the API sometimes does).
const String _timeSeriesBody = '''
{
  "meta": {"symbol": "ACME", "interval": "1day", "currency": "USD"},
  "values": [
    {"datetime": "2024-01-04", "open": "11.00", "high": "12.50", "low": "10.90", "close": "12.25", "volume": "1000"},
    {"datetime": "2024-01-03", "open": "10.00", "high": "11.10", "low": "9.80", "close": "10.00", "volume": "900"},
    {"datetime": "2024-01-03", "open": "10.00", "high": "11.10", "low": "9.80", "close": "11.00", "volume": "950"}
  ],
  "status": "ok"
}
''';

/// Builds the body TwelveData answers with HTTP 200 when a request fails with [code].
String _twelveDataError(int code, String message) =>
    jsonEncode(<String, Object>{'code': code, 'message': message, 'status': 'error'});

/// Runs [body] with every top-level `http` call answered by [handler], recording each request in [requests].
Future<T> _withBackend<T>(
  Future<T> Function() body,
  List<Uri> requests,
  Future<http.Response> Function(http.Request request) handler,
) {
  return http.runWithClient<Future<T>>(
    body,
    () => MockClient((http.Request request) {
      requests.add(request.url);
      return handler(request);
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Security security;
  late List<Uri> requests;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{settingKeyStockApiKey: 'test-key'});
    await PreferenceController.to.init();
    security = createTestSecurity('ACME');
    requests = <Uri>[];
  });

  tearDown(() {
    SnackBarService.clearQueue();
    Data().clearExistingData();
    PreferenceController.instance = null;
  });

  group('loadFromBackendAndSaveToCache', () {
    test('caches one price per date and moves the security to the latest price', () async {
      final StockPriceHistoryCache result = await _withBackend(
        () => loadFromBackendAndSaveToCache('ACME'),
        requests,
        (http.Request request) async => http.Response(_timeSeriesBody, 200),
      );

      expect(requests.single.host, 'api.twelvedata.com');
      expect(requests.single.queryParameters['symbol'], 'acme');
      expect(requests.single.queryParameters['apikey'], 'test-key');

      // read back from the cache, the duplicated date keeps its last value
      expect(result.status, StockLookupStatus.foundInCache);
      expect(result.lastDateTime, isNotNull);
      final Map<DateTime, double> priceByDate = <DateTime, double>{
        for (final StockDatePrice price in result.prices) price.date: price.price,
      };
      expect(priceByDate, <DateTime, double>{DateTime(2024, 1, 4): 12.25, DateTime(2024, 1, 3): 11.0});
      expect(PreferenceController.to.getString('stock-acme'), startsWith('"date","price"\n'));

      expect(security.fieldPrice.value.asDouble(), 12.25);
      expect(security.fieldLastPrice.value.asDouble(), 12.25);
      expect(security.fieldPriceDate.value, DateTime(2024, 1, 4));
    });

    test('keeps a security price that is newer than the downloaded history', () async {
      security.fieldPrice.value.setAmount(99);
      security.fieldPriceDate.value = DateTime(2025, 6, 1);

      await _withBackend(
        () => loadFromBackendAndSaveToCache('ACME'),
        requests,
        (http.Request request) async => http.Response(_timeSeriesBody, 200),
      );

      expect(security.fieldPrice.value.asDouble(), 99);
      expect(security.fieldPriceDate.value, DateTime(2025, 6, 1));
      expect(PreferenceController.to.getString('stock-acme'), contains('12.25'));
    });

    test('reports an invalid API key without caching anything', () async {
      for (final int code in <int>[401, 409]) {
        final StockPriceHistoryCache result = await _withBackend(
          () => loadFromBackendAndSaveToCache('ACME'),
          requests,
          (http.Request request) async => http.Response(_twelveDataError(code, 'apikey is incorrect'), 200),
        );

        expect(result.status, StockLookupStatus.invalidApiKey, reason: 'code $code');
        expect(PreferenceController.to.getString('stock-acme'), isEmpty);
      }
    });

    test('flags an unknown symbol as invalid in the cache', () async {
      for (final int code in <int>[403, 404]) {
        await PreferenceController.to.remove('stock-acme');
        final StockPriceHistoryCache result = await _withBackend(
          () => loadFromBackendAndSaveToCache('ACME'),
          requests,
          (http.Request request) async => http.Response(_twelveDataError(code, 'symbol not found'), 200),
        );

        expect(result.status, StockLookupStatus.invalidSymbol, reason: 'code $code');
        expect(PreferenceController.to.getString('stock-acme'), flagAsInvalidSymbol);
      }
    });

    test('treats an unexpected payload as an error and does not cache it', () async {
      final StockPriceHistoryCache result = await _withBackend(
        () => loadFromBackendAndSaveToCache('ACME'),
        requests,
        (http.Request request) async => http.Response('{"status": "ok"}', 200),
      );

      expect(result.status, StockLookupStatus.error);
      expect(result.prices, isEmpty);
      expect(PreferenceController.to.getString('stock-acme'), isEmpty);
      expect(security.fieldPrice.value.asDouble(), 1);
    });
  });

  group('getFromCacheOrBackend', () {
    test('downloads again when the cached entry cannot be read', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{settingKeyStockApiKey: 'test-key', 'stock-acme': 42});
      await PreferenceController.to.init();

      final StockPriceHistoryCache result = await _withBackend(
        () => getFromCacheOrBackend('ACME'),
        requests,
        (http.Request request) async => http.Response(_timeSeriesBody, 200),
      );

      expect(requests, hasLength(1));
      expect(result.status, StockLookupStatus.foundInCache);
      expect(result.prices, hasLength(2));
    });

    test('keeps the cached prices, undated, when their saved date cannot be read', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        settingKeyStockApiKey: 'test-key',
        'stock-acme': '"date","price"\n2024-01-04,12.25',
        'stock-date-acme': 'not a date',
      });
      await PreferenceController.to.init();

      final StockPriceHistoryCache result = await _withBackend(
        () => getFromCacheOrBackend('ACME'),
        requests,
        (http.Request request) async => http.Response(_timeSeriesBody, 200),
      );

      expect(requests, isEmpty);
      expect(result.status, StockLookupStatus.foundInCache);
      expect(result.lastDateTime, isNull);
      expect(result.prices.single.price, 12.25);
    });
  });
}
