import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A reply the [FakeOllamaServer] sends back: an HTTP [statusCode] and a text [body].
class FakeOllamaReply {
  /// Creates a reply with [statusCode] and [body].
  const FakeOllamaReply(this.statusCode, this.body);

  /// Creates a 200 reply whose body is [json] encoded as JSON.
  FakeOllamaReply.json(Object json) : statusCode = HttpStatus.ok, body = jsonEncode(json);

  /// HTTP status code of the reply.
  final int statusCode;

  /// Text body of the reply.
  final String body;
}

/// A request received by the [FakeOllamaServer].
class FakeOllamaRequest {
  /// Creates a record of a [method] request to [uri] with [body] and [contentType].
  const FakeOllamaRequest({required this.method, required this.uri, required this.body, this.contentType});

  /// HTTP method, `GET` or `POST`.
  final String method;

  /// Requested URI.
  final Uri uri;

  /// Text body sent with the request; empty for `GET`.
  final String body;

  /// Content type the request declared, if any.
  final ContentType? contentType;

  /// The [body] decoded as a JSON object.
  Map<String, dynamic> get json => jsonDecode(body) as Map<String, dynamic>;
}

/// An in-memory stand-in for the local Ollama HTTP API: it records each request and answers it with [handler],
/// without opening any socket. Install it around code under test with [run].
class FakeOllamaServer {
  /// Creates a server that answers each request with [handler]; a handler that throws makes the request fail.
  FakeOllamaServer(this.handler);

  /// Returns the reply for a request; throwing simulates a connection failure.
  FutureOr<FakeOllamaReply> Function(FakeOllamaRequest request) handler;

  /// Every request received, in order.
  final List<FakeOllamaRequest> requests = <FakeOllamaRequest>[];

  /// How many clients were closed with `force: true` (requests aborted).
  int forcedCloses = 0;

  /// Runs [body] with every `HttpClient` it creates answered by this server.
  Future<T> run<T>(Future<T> Function() body) {
    return HttpOverrides.runZoned<Future<T>>(body, createHttpClient: (SecurityContext? _) => _FakeHttpClient(this));
  }

  /// Overrides that answer every `HttpClient` from this server, for installing as `HttpOverrides.global`
  /// when the code under test outlives a [run] zone (widget tests).
  HttpOverrides get overrides => _FakeOllamaHttpOverrides(this);
}

/// Routes every `HttpClient` the app creates to a [FakeOllamaServer].
class _FakeOllamaHttpOverrides extends HttpOverrides {
  /// Creates overrides that answer from [_server].
  _FakeOllamaHttpOverrides(this._server);

  final FakeOllamaServer _server;

  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient(_server);
}

/// An `HttpClient` that sends its requests to a [FakeOllamaServer].
class _FakeHttpClient implements HttpClient {
  /// Creates a client that talks to [_server].
  _FakeHttpClient(this._server);

  final FakeOllamaServer _server;

  /// Requests made by this client whose reply has not been delivered yet, failed when the client is force-closed.
  final List<Completer<HttpClientResponse>> _pending = <Completer<HttpClientResponse>>[];

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest(this, 'GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _FakeHttpClientRequest(this, 'POST', url);

  @override
  void close({bool force = false}) {
    if (!force) {
      return;
    }
    _server.forcedCloses++;
    for (final Completer<HttpClientResponse> pending in _pending) {
      if (!pending.isCompleted) {
        pending.completeError(const HttpException('Connection closed before full header was received'));
      }
    }
  }

  /// Records [request] on the server and answers it with the server handler's reply.
  Future<HttpClientResponse> _send(FakeOllamaRequest request) {
    _server.requests.add(request);
    final Completer<HttpClientResponse> completer = Completer<HttpClientResponse>();
    _pending.add(completer);
    Future<FakeOllamaReply>.sync(() => _server.handler(request)).then(
      (FakeOllamaReply reply) {
        if (!completer.isCompleted) {
          completer.complete(_FakeHttpClientResponse(reply));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completer.isCompleted) {
          completer.completeError(error, stackTrace);
        }
      },
    );
    return completer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An `HttpClientRequest` that collects its body and hands it to the [_FakeHttpClient] on close.
class _FakeHttpClientRequest implements HttpClientRequest {
  /// Creates a [method] request to [uri] sent through [_client].
  _FakeHttpClientRequest(this._client, this.method, this.uri);

  final _FakeHttpClient _client;

  /// Bytes added to the request body.
  final List<int> _bodyBytes = <int>[];

  @override
  final String method;

  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  void add(List<int> data) => _bodyBytes.addAll(data);

  @override
  Future<HttpClientResponse> close() => _client._send(
    FakeOllamaRequest(method: method, uri: uri, body: utf8.decode(_bodyBytes), contentType: headers.contentType),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Request headers that only keep the content type.
class _FakeHttpHeaders implements HttpHeaders {
  @override
  ContentType? contentType;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An `HttpClientResponse` that streams a [FakeOllamaReply] body as UTF-8.
class _FakeHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  /// Creates a response delivering [_reply].
  _FakeHttpClientResponse(this._reply);

  final FakeOllamaReply _reply;

  @override
  int get statusCode => _reply.statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(utf8.encode(_reply.body)).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
