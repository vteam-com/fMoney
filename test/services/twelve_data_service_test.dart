import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/twelve_data_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs [twelveDataGet] for the `quote` endpoint with every request answered by [response], recording each in
/// [requests].
Future<TwelveDataReply> _get(http.Response response, List<Uri> requests) {
  return http.runWithClient<Future<TwelveDataReply>>(
    () => twelveDataGet('quote', <String, String>{'symbol': 'acme'}),
    () => MockClient((http.Request request) async {
      requests.add(request.url);
      return response;
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Uri> requests;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{settingKeyStockApiKey: 'test-key'});
    await PreferenceController.to.init();
    requests = <Uri>[];
  });

  tearDown(() => PreferenceController.instance = null);

  test('asks the endpoint with the parameters and the API key, and decodes the answer', () async {
    final TwelveDataReply reply = await _get(http.Response('{"price": "12.25"}', 200), requests);

    expect(requests.single.toString(), 'https://api.twelvedata.com/quote?symbol=acme&apikey=test-key');
    expect(reply.json, <String, dynamic>{'price': '12.25'});
    expect(reply.statusCode, Constants.httpStatusOk);
    expect(reply.apiErrorCode, isNull);
    expect(reply.error, isEmpty);
  });

  test('reports the error code and message TwelveData answers in its payload', () async {
    final TwelveDataReply reply = await _get(
      http.Response(jsonEncode(<String, Object>{'code': 404, 'message': 'symbol not found', 'status': 'error'}), 200),
      requests,
    );

    expect(reply.json, isNull);
    expect(reply.apiErrorCode, Constants.httpStatusNotFound);
    expect(reply.error, 'symbol not found');
  });

  test('reports a failed request with its status and body', () async {
    final TwelveDataReply reply = await _get(http.Response('Service unavailable', 503), requests);

    expect(reply.json, isNull);
    expect(reply.statusCode, 503);
    expect(reply.apiErrorCode, isNull);
    expect(reply.error, 'Service unavailable');
  });

  test('reports a payload that is not JSON', () async {
    final TwelveDataReply reply = await _get(http.Response('<html>', 200), requests);

    expect(reply.json, isNull);
    expect(reply.statusCode, Constants.httpStatusOk);
    expect(reply.error, contains('FormatException'));
  });
}
