# King Auto Flutter

King Auto mobil uygulamasının Flutter başlangıç projesi.

## Gereksinimler
- Flutter SDK (stable)
- Dart SDK (Flutter ile gelir)
- VS Code ve Flutter/Dart eklentileri

## Çalıştırma

Sunucu bilgileri derleme sırasında verilir. Değerleri Git dışındaki `supabase.local.json` dosyasında tutun:

```json
{
  "SUPABASE_URL": "https://<proje>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<publishable anahtar>",
  "KING_AI_BACKEND_URL": "https://<ai-gateway-adresi>",
  "TERMS_OF_USE_URL": "https://<onayli-kullanim-kosullari-url>",
  "KVKK_NOTICE_URL": "https://<onayli-kvkk-url>",
  "PRIVACY_POLICY_URL": "https://<onayli-gizlilik-url>"
}
```

```bash
flutter pub get
flutter run --dart-define-from-file=supabase.local.json
flutter build appbundle --release --dart-define-from-file=supabase.local.json
```

- `service_role` veya `sb_secret_` anahtarını istemciye asla vermeyin; uygulama bu anahtarlarla açılmaz.
- `SUPABASE_URL` veya `SUPABASE_PUBLISHABLE_KEY` eksikse uygulama çökmez, yapılandırma hata ekranı gösterir. `KING_AI_BACKEND_URL` eksikse yalnızca AI asistanı devre dışı kalır.
- `USE_SUPABASE_*` bayrakları varsayılan olarak **açıktır**; canlı derlemede tanımlamanız gerekmez.

## Android imzalama

Git dışındaki `android/key.properties` dosyasına `storeFile` (`android/` klasörüne göre yol), `storePassword`, `keyAlias` ve `keyPassword` yazın. Dosya yoksa release derlemesi debug anahtarıyla imzalanır ve Google Play'e yüklenemez.

## GitHub Actions

[`android.yml`](./.github/workflows/android.yml) her push ve pull request'te analiz ve testleri çalıştırır. İmzalı APK/AAB yalnızca **Actions → Test ve Android → Run workflow** ile veya `v1.0.0` gibi bir etiketle üretilir.

Gerekli secret'lar: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`. İsteğe bağlı: `KING_AI_BACKEND_URL`. Biri eksikse imzalı derleme uyarı vererek atlanır.

## Durum

- E-posta/şifre, Google OAuth, e-posta doğrulama ve parola kurtarma akışları Supabase Auth kullanır.
- King AI erişimi Supabase Auth oturum belirteciyle backend üzerinden yapılır; Groq anahtarı yalnızca sunucu ortamında tutulur.
- Supabase profil oluşturma tetikleyicisi, kayıt metadata'sından profil alanlarını yazar.
- `Firebase UID` ile `Supabase UID` arasında otomatik eşleme, e-posta birleştirme veya parola taşıma yapılmaz.
- Tüm modüller Supabase kullanır. Repository'lerdeki Firestore kodu yalnızca veri geçişi doğrulanana kadar duran yedektir; uygulama Firebase'i başlatmaz.
- Production Supabase'e bağlanılmaz ve migration'lar otomatik uygulanmaz. Yerel test için yalnızca Git dışındaki `supabase.local.json` ve backend `.env` yapılandırmalarını kullanın.

Backend kurulumu ve yerel auth redirect ayarları için [backend/README.md](./backend/README.md) dosyasına bakın.

Not: Bu sürüm Figma'nın birebir ekran aktarımı değildir. Figma MCP erişim sınırına ulaşıldığı için ilk çalışan temel, mevcut dosya metaverisi ve marka tokenlarıyla hazırlandı. Tasarım bağlamı yeniden erişilebilir olduğunda ekranlar Figma görsellerine göre eşleştirilmeli ve doğrulanmalıdır.
