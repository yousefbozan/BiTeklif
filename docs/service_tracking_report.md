# King Auto — 8. aşama servis takip

## Oluşturulan ekranlar

- `/service-tracking`: müşterinin aktif servis kayıtları.
- `/service-tracking/:jobId`: Supabase Realtime servis durum zaman çizelgesi.
- Durum geçmişi, işletme/personel bilgisi, açıklama, zaman ve fotoğraf URL alanları için veri modeli hazırlandı.

## Tamamlanan özellikler

- Servis işi, durum geçmişi ve teslim kaydı modelleri.
- Supabase Realtime ile servis işi ve status history akışları.
- Son bilinen Supabase verisi bağlantı kesintisinde StreamBuilder tarafından korunur; hata durumu kullanıcıya gösterilir.
- Araç teslimata hazır olduğunda kullanıcı teslim doğrulaması yapabilir.
- Durum geçmişi append-only migration politikalarıyla güncellenemez/silinemez.
- İşletme yalnızca kendi `business_id` claim’iyle servis işini güncelleyebilir.

## Supabase migration

[202612070002_service_tracking.sql](../supabase/migrations/202612070002_service_tracking.sql) şu tabloları oluşturur/genişletir:

`service_jobs`, `service_job_status_history`, `service_job_notes`, `service_job_photos`, `service_job_tasks`, `service_diagnosis_reports`, `service_job_assignments`, `vehicle_handover_records`, `service_delivery_records`, `partner_service_notifications`.

RLS müşteri kayıtlarını `customer_id/user_id`, işletme kayıtlarını JWT `business_id` claim’i ile sınırlar. Realtime publication `service_jobs` ve `service_job_status_history` için eklenir.

## Eksikler

- Gerçek Supabase URL/anon key ve Supabase Auth oturumu verilmedi.
- İşletme paneli bu aşamada geliştirilmedi; yalnızca backend yetkilendirme ve veri modeli hazırlandı.
- Supabase Storage fotoğraf yükleme UI’ı ve FCM/Edge Function bildirim gönderimi mevcut değil.
- Ek işlem onayı ve dijital fatura geliştirilmedi.
- Önceki Firebase servis/teklif kayıtları Supabase `service_jobs` kayıtlarına otomatik migrate edilmedi.

## Test

Yeni servis takip Dart dosyaları VS Code problem taramasından hatasız geçti. Flutter SDK PATH üzerinde bulunmadığı için `flutter pub get`, `flutter analyze` ve `flutter test` çalıştırılamadı.
