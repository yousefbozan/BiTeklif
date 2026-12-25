# King Auto — 7. aşama partner hizmetleri

## Ekranlar

- Çekici talebi: `/screen/14`
- Oto yıkama rezervasyonu: `/screen/15`
- Fenni muayene vale: `/screen/69`

Ekranlar gerçek Flutter widget’larıyla oluşturuldu. Figma ekran görüntüleri arka plan olarak kullanılmadı.

## Supabase

- `supabase_flutter` bağımlılığı eklendi.
- Supabase başlatması yalnızca Supabase URL ve publishable key build-time tanımlandığında yapılır.
- Service Role Key mobil uygulamaya eklenmedi.
- Flutter giriş/kayıt/parola akışlarında tek kimlik Supabase Auth'tur. Firebase UID eşlemesi yapılmaz; Firebase Firestore kullanan eski modüller ayrı veri geçişi gerektirir.
- Migration: `supabase/migrations/202612070001_partner_services.sql`
- Tablolar: towing requests/providers/offers, car wash businesses/services/reservations, inspection valet requests, valet assignments, handover records, photos ve notifications.
- RLS politikaları kullanıcı kayıtlarını kullanıcı kimliğiyle sınırlar; sağlayıcı/işletme yazma işlemleri için rol claim’leri ve ayrı backend/Edge Function gereklidir.
- Oto yıkama rezervasyonlarında aynı işletme ve zaman aralığı için PostgreSQL exclusion constraint bulunur.

## Eksik yapılandırmalar

- Production Supabase'e bağlanılmamalı; migration ve RLS doğrulaması izole yerel yığında yapılmalıdır.
- Partner ekranları Supabase Auth oturumu ve karşılık gelen yerel şema/migration'ları gerektirir.
- Harita/geolocator, Storage/image picker ve FCM mevcut değil.
- Gerçek sağlayıcı, fiyat, sürücü ve konum verisi gösterilmez.
- İşletme ve yönetici panelleri bu aşamada yapılmadı.

## Test

Yeni Dart dosyalarında VS Code problem taraması temizdir. Ortamda Flutter SDK PATH üzerinde olmadığı için `flutter pub get`, `flutter analyze` ve `flutter test` çalıştırılamadı.

## Kurulum

```powershell
flutter pub get
flutter run --dart-define-from-file=app.local.json
```

Service Role Key kesinlikle kullanılmamalıdır.
