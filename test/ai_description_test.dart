import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/network/api_client.dart';
import 'package:gruhasankalp_mobile/features/gruha_ai/presentation/providers/ai_provider.dart';

/// Answers the AI endpoint with a fixed reply and remembers what was sent.
class _AiApi implements HttpClientAdapter {
  _AiApi(this.reply);
  final Map<String, dynamic> reply;
  Map<String, dynamic>? sent;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    sent = Map<String, dynamic>.from(options.data as Map);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': reply}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container(_AiApi api) => ProviderContainer(overrides: [
      dioProvider.overrideWith((ref) =>
          Dio(BaseOptions(baseUrl: 'http://test.local/api'))..httpClientAdapter = api),
    ]);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('asks for a description, not a search', () async {
    final api = _AiApi({'text': ' A 2 BHK in Kondapur. ', 'propertyIds': [], 'actionType': 'description'});
    final c = _container(api);
    addTearDown(c.dispose);
    final text = await c.read(aiRemoteDataSourceProvider).describeListing('2 BHK in Kondapur');
    expect(text, 'A 2 BHK in Kondapur.');
    expect(api.sent, {'query': '2 BHK in Kondapur', 'purpose': 'description'});
  });

  test('a search answer is refused as a description', () async {
    final api = _AiApi({'text': 'Here are the top 3 matches for your query:', 'propertyIds': ['p1'], 'actionType': null});
    final c = _container(api);
    addTearDown(c.dispose);
    await expectLater(
      c.read(aiRemoteDataSourceProvider).describeListing('2 BHK in Kondapur'),
      throwsFormatException,
    );
  });
}
