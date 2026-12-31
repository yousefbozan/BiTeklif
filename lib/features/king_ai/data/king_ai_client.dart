import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../../core/supabase/supabase_config.dart';

enum KingAiAvailability {
  ready(''),
  signedOut('King AI için önce hesabınıza giriş yapın.'),
  notConfigured('King AI bu sürümde yapılandırılmamış. Diğer özellikler çalışmaya devam eder.');

  const KingAiAvailability(this.message);
  final String message;
}

class KingAiClient {
  KingAiClient({HttpClient? httpClient})
      : _httpClient = httpClient ?? HttpClient();

  static const _baseUrl = String.fromEnvironment('KING_AI_BACKEND_URL');
  final HttpClient _httpClient;

  // Limits enforced by backend/src/server.js.
  static const maxMessages = 24;
  static const maxMessageChars = 4000;

  static KingAiAvailability get availability {
    final client = SupabaseConfig.client;
    if (client == null || !isValidBaseUrl(_baseUrl)) {
      return KingAiAvailability.notConfigured;
    }
    return client.auth.currentSession == null
        ? KingAiAvailability.signedOut
        : KingAiAvailability.ready;
  }

  /// The session token travels in this request, so release builds need https.
  static bool isValidBaseUrl(String value, {bool release = kReleaseMode}) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return false;
    return uri.scheme == 'https' || (!release && uri.scheme == 'http');
  }

  /// Keeps the newest turns within the gateway limits, starting with a user turn.
  static List<Map<String, String>> trimHistory(
      List<Map<String, String>> messages) {
    var recent = messages.length > maxMessages
        ? messages.sublist(messages.length - maxMessages)
        : messages;
    recent = recent.skipWhile((item) => item['role'] != 'user').toList();
    return [
      for (final item in recent)
        {
          'role': item['role']!,
          'content': item['content']!.length > maxMessageChars
              ? item['content']!.substring(0, maxMessageChars)
              : item['content']!,
        }
    ];
  }

  void close() => _httpClient.close(force: true);

  Stream<String> streamReply(List<Map<String, String>> messages) async* {
    try {
      yield* _streamReply(messages);
    } on SocketException {
      throw const KingAiException(
          'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edin.');
    } on HttpException {
      throw const KingAiException('King AI bağlantısı kesildi. Tekrar deneyin.');
    } on TimeoutException {
      throw const KingAiException('King AI yanıt süresi doldu. Tekrar deneyin.');
    } on AuthException {
      throw const KingAiException(
          'Oturum doğrulanamadı. Lütfen yeniden giriş yapın.');
    }
  }

  Stream<String> _streamReply(List<Map<String, String>> messages) async* {
    if (!isValidBaseUrl(_baseUrl)) {
      throw KingAiException(KingAiAvailability.notConfigured.message);
    }
    final client = SupabaseConfig.client;
    if (client == null) {
      throw const KingAiException('Supabase yapılandırması eksik.');
    }
    var session = client.auth.currentSession;
    if (session == null) {
      throw const KingAiException('King AI için önce hesabınıza giriş yapın.');
    }
    if (session.isExpired) {
      final response = await client.auth.refreshSession();
      session = response.session;
    }
    final token = session?.accessToken;
    if (token == null || token.isEmpty) {
      throw const KingAiException('King AI için önce hesabınıza giriş yapın.');
    }

    final uri = Uri.parse('$_baseUrl/v1/chat');
    final request =
        await _httpClient.postUrl(uri).timeout(const Duration(seconds: 10));
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
      ..contentType = ContentType.json
      ..set(HttpHeaders.acceptHeader, 'text/event-stream');
    request.write(jsonEncode({'messages': trimHistory(messages)}));

    final response = await request.close().timeout(const Duration(seconds: 35));
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      switch (response.statusCode) {
        case HttpStatus.unauthorized:
          throw const KingAiException(
              'Oturum doğrulanamadı. Lütfen yeniden giriş yapın.');
        case HttpStatus.tooManyRequests:
          throw const KingAiException(
              'Çok fazla istek gönderildi. Biraz sonra tekrar deneyin.');
        default:
          throw const KingAiException(
              'King AI şu anda yanıt veremiyor. Lütfen tekrar deneyin.');
      }
    }

    var eventData = <String>[];
    try {
      await for (final line in response
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .timeout(const Duration(seconds: 40))) {
        if (line.isEmpty) {
          final data = eventData.join('\n');
          eventData.clear();
          if (data == '[DONE]') return;
          if (!data.startsWith('{')) continue;
          final event = jsonDecode(data) as Map<String, dynamic>;
          if (event['error'] != null) {
            throw const KingAiException(
                'King AI bağlantısında bir hata oluştu.');
          }
          final delta = event['delta'];
          if (delta is String && delta.isNotEmpty) yield delta;
        } else if (line.startsWith('data:')) {
          eventData.add(line.substring(5).trim());
        }
      }
    } on TimeoutException {
      throw const KingAiException(
          'King AI yanıt süresi doldu. Tekrar deneyin.');
    } on FormatException {
      throw const KingAiException('King AI yanıtı okunamadı.');
    }
  }
}

class KingAiException implements Exception {
  const KingAiException(this.message);
  final String message;

  @override
  String toString() => message;
}
