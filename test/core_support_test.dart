import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/utils/image_input.dart';
import 'package:king_auto/core/widgets/config_error_app.dart';
import 'package:king_auto/features/king_ai/data/king_ai_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Yapılandırma eksik, geçersiz veya gizli anahtarlıysa reddedilir', () {
    const url = 'https://ornek.supabase.co';
    expect(SupabaseConfig.validate(url: '', key: ''), isNotNull);
    expect(SupabaseConfig.validate(url: 'ornek', key: 'anon'), isNotNull);
    expect(SupabaseConfig.validate(url: url, key: ''), isNotNull);
    expect(
        SupabaseConfig.validate(url: url, key: 'sb_secret_abc'), isNotNull);
    expect(
        SupabaseConfig.validate(url: url, key: 'sb_publishable_abc'), isNull);
  });

  testWidgets('Eksik dart-define çökme yerine açıklama ekranı gösterir',
      (tester) async {
    var retried = false;
    await tester.pumpWidget(ConfigErrorApp(
        problem: 'SUPABASE_URL tanımlı değil.', onRetry: () => retried = true));
    expect(find.textContaining('SUPABASE_URL'), findsWidgets);
    await tester.tap(find.byType(FilledButton));
    expect(retried, isTrue);
  });

  test('Hatalar ham sunucu metni olmadan Türkçeye çevrilir', () {
    expect(describeError(const SocketException('x')).kind, FailureKind.offline);
    final denied = describeError(const PostgrestException(
        message: 'permission denied for table vehicles', code: '42501'));
    expect(denied.kind, FailureKind.unauthorized);
    expect(denied.message, isNot(contains('vehicles')));
    expect(describeError(StateError('Aktif Supabase oturumu bulunamadı.')).kind,
        FailureKind.signedOut);
    final pending = describeError(const PostgrestException(
        message: 'Could not find the function', code: 'PGRST202'));
    expect(pending.kind, FailureKind.configuration);
    expect(pending.message, startsWith('Beklemede'));
    expect(friendlyError(Exception('relation "x" does not exist')),
        isNot(contains('relation')));
  });

  test('Tutar ve süre biçimleri', () {
    expect(formatPrice(1250), '1.250 ₺');
    expect(formatPrice(1250.5), '1.250,50 ₺');
    expect(parsePrice('1.250,50'), 1250.5);
    expect(parsePrice('1.250'), 1250);
    expect(parsePrice('-5'), isNull);
    expect(parsePrice('abc'), isNull);
    expect(formatDuration(90), '1 saat 30 dakika');
    expect(foldTurkish('IŞIK İnşaat'), 'isik insaat');
  });

  test('Dosya türü uzantıdan değil içerikten belirlenir', () {
    expect(sniffImageType(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0]))?.extension,
        'jpg');
    expect(sniffImageType(Uint8List.fromList('%PDF-1.7'.codeUnits)), isNull);
    expect(sniffImageType(Uint8List(0)), isNull);
  });

  test('AI adresi yayında yalnızca https kabul eder', () {
    expect(KingAiClient.isValidBaseUrl('https://ai.ornek.com', release: true),
        isTrue);
    expect(KingAiClient.isValidBaseUrl('http://ai.ornek.com', release: true),
        isFalse);
    expect(KingAiClient.isValidBaseUrl('', release: false), isFalse);
  });
}
