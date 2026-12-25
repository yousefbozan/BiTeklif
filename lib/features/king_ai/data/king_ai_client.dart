import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/supabase/supabase_config.dart';

class KingAiClient {
  KingAiClient({HttpClient? httpClient})
      : _httpClient = httpClient ?? HttpClient();

  static const _baseUrl = String.fromEnvironment('KING_AI_BACKEND_URL');
  final HttpClient _httpClient;

  Stream<String> streamReply(List<Map<String, String>> messages) async* {
    if (_baseUrl.isEmpty) {
      throw const KingAiException('King AI sunucu adresi yapılandırılmamış.');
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
    request.write(jsonEncode({'messages': messages}));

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
