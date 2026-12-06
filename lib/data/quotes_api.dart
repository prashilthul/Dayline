import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'quote.dart';

enum ApiFailure { missingKey, rejected, quota, network, malformed }

class ApiException implements Exception {
  const ApiException(this.failure, [this.message]);

  final ApiFailure failure;
  final String? message;

  String get copy => switch (failure) {
        ApiFailure.missingKey => 'no key on this device',
        ApiFailure.rejected => 'this key was rejected',
        ApiFailure.quota => 'daily limit reached',
        ApiFailure.network => 'no connection',
        ApiFailure.malformed => 'unexpected reply',
      };

  @override
  String toString() => 'ApiException($failure: ${message ?? ""})';
}

/// API Ninjas v2 quote endpoints.
///
/// The app asks for one quote at a time, filtered by a single topic: the API
/// AND-filters categories, so a multi-topic request would return fewer lines.
class QuotesApi {
  QuotesApi({http.Client? client, this.timeout = const Duration(seconds: 12)})
      : _client = client ?? http.Client();

  static const String host = 'https://api.api-ninjas.com';

  final http.Client _client;
  final Duration timeout;

  Future<Quote> random({required String key, String? topic}) {
    // No `limit`: it is premium-only and answers free keys with a 400. The
    // endpoint returns a single quote by default.
    return _one(
      Uri.parse('$host/v2/randomquotes').replace(queryParameters: topic == null ? null : {'categories': topic}),
      key,
    );
  }

  Future<Quote> quoteOfTheDay({required String key}) =>
      _one(Uri.parse('$host/v2/quoteoftheday'), key);

  Future<Quote> _one(Uri uri, String key) async {
    http.Response response;
    try {
      response = await _client.get(uri, headers: {'X-Api-Key': key}).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(ApiFailure.network);
    } catch (_) {
      throw const ApiException(ApiFailure.network);
    }

    switch (response.statusCode) {
      case 200:
        break;
      case 401 || 403:
        throw const ApiException(ApiFailure.rejected);
      case 402 || 429:
        throw const ApiException(ApiFailure.quota);
      default:
        throw ApiException(ApiFailure.malformed, 'http ${response.statusCode}');
    }

    final quotes = parseQuotes(response.body);
    if (quotes.isEmpty) {
      throw const ApiException(ApiFailure.malformed, 'no quotes in body');
    }
    return quotes.first;
  }

  void close() => _client.close();
}

/// Parses either shape the provider returns: a bare list, or a list under
/// `quotes`. Anything else is malformed rather than silently empty.
List<Quote> parseQuotes(String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw const ApiException(ApiFailure.malformed, 'not json');
  }
  final dynamic list = decoded is List
      ? decoded
      : decoded is Map && decoded['quotes'] is List
          ? decoded['quotes']
          : null;
  if (list is! List) return const [];
  return [
    for (final item in list) ?Quote.fromJson(item),
  ];
}