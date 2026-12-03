import 'package:http/http.dart' as http;

/// Thrown when the Enable Banking API answers with an error, as opposed to the request not reaching it.
class EnableBankingApiException extends http.ClientException {
  /// Creates the exception from the API's error [message] for the request to [uri].
  EnableBankingApiException(super.message, [super.uri]);
}
