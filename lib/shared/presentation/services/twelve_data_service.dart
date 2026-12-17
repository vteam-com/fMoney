import 'package:http/http.dart' as http;
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Host of the TwelveData stock market API.
const String _twelveDataHost = 'api.twelvedata.com';

/// Query parameter carrying the user's TwelveData API key.
const String _keyApiKey = 'apikey';

/// Payload key of the error code TwelveData answers, with HTTP 200, when a request fails.
const String _keyErrorCode = 'code';

/// Payload key of the error message that comes with [_keyErrorCode].
const String _keyErrorMessage = 'message';

/// The error codes TwelveData answers in its payload: a refused API key (401), an unknown symbol (403, 404)
/// or no API credits left (409).
const List<int> twelveDataApiErrorCodes = <int>[
  Constants.httpStatusUnauthorized,
  Constants.httpStatusForbidden,
  Constants.httpStatusNotFound,
  Constants.httpStatusConflict,
];

/// The answer of a [twelveDataGet] request: its decoded payload, or why there is none.
class TwelveDataReply {
  /// Creates a reply; [json] is null when the request failed.
  const TwelveDataReply({this.json, this.statusCode = Constants.httpStatusOk, this.apiErrorCode, this.error = ''});

  /// The decoded payload, or null when the request failed.
  final MyJson? json;

  /// The HTTP status of the answer; TwelveData reports its own errors with [Constants.httpStatusOk] and an
  /// [apiErrorCode].
  final int statusCode;

  /// The error code TwelveData answered in its payload, one of [twelveDataApiErrorCodes]; null otherwise.
  final int? apiErrorCode;

  /// What went wrong, empty on success: the API's error message, the body of a failed HTTP request,
  /// or why the payload could not be read.
  final String error;
}

/// GETs [endpoint] (such as `time_series`) of the TwelveData API with the query [parameters] and the user's
/// API key, within [Constants.httpRequestTimeout]. Callers decide how to show a failed [TwelveDataReply].
Future<TwelveDataReply> twelveDataGet(String endpoint, Map<String, String> parameters) async {
  final Uri uri = Uri.https(_twelveDataHost, '/$endpoint', <String, String>{
    ...parameters,
    _keyApiKey: PreferenceController.to.apiKeyForStocks,
  });
  final http.Response response = await http.get(uri).timeout(Constants.httpRequestTimeout);
  if (response.statusCode != Constants.httpStatusOk) {
    return TwelveDataReply(statusCode: response.statusCode, error: response.body);
  }
  try {
    final MyJson data = json.decode(response.body) as MyJson;
    final Object? code = data[_keyErrorCode];
    if (code is int && twelveDataApiErrorCodes.contains(code)) {
      return TwelveDataReply(apiErrorCode: code, error: data[_keyErrorMessage]?.toString() ?? '');
    }
    return TwelveDataReply(json: data);
  } catch (error) {
    return TwelveDataReply(error: error.toString());
  }
}
