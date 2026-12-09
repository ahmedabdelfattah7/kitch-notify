import 'dart:collection';

import 'package:dio/dio.dart';

/// A request as it reached the server. Copied when it is sent, because Dio
/// reuses one options object for a retry.
final class SentRequest {
  SentRequest(RequestOptions options)
    : method = options.method,
      path = options.path,
      queryParameters = Map.of(options.queryParameters),
      headers = Map.of(options.headers),
      data = options.data;

  final String method;
  final String path;
  final Map<String, Object?> queryParameters;
  final Map<String, Object?> headers;
  final Object? data;
}

/// Answers requests without a network and records each one. Answers queued
/// with [answerNext] go first, in order; after them every request gets
/// [status] and [body].
final class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter({this.status = 200, this.body = '{}'});

  int status;
  String body;
  final _queued = Queue<(int, String)>();
  final List<SentRequest> requests = [];

  SentRequest get last => requests.last;

  /// Answers the next request with [status] and [body].
  void answerNext(int status, [String body = '{}']) =>
      _queued.add((status, body));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(SentRequest(options));
    final (status, body) = _queued.isEmpty
        ? (this.status, this.body)
        : _queued.removeFirst();
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A [Dio] for the dashboard API whose requests [adapter] answers.
Dio dioOver(FakeHttpAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'http://test/api'))..httpClientAdapter = adapter;
