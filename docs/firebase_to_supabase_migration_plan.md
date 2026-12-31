# SanAİ360 / BiTeklif — Firebase → Supabase Geçiş Envanteri ve Mimari Planı

> **Durum:** Taslak / Mimari Plan (Onay bekliyor)  
> **Kural:** Bu aşamada hiçbir Firebase kodu, bağımlılığı (`pubspec.yaml`) veya `firestore.rules` dosyası silinmemiştir.  
> **Doğrulama Notu:** Bu çalışma ortamında `supabase` CLI kurulu olmadığı için PostgreSQL migration'ları ve `pgTAP` (`supabase/tests/database/target_schema.test.sql`) testleri **çalıştırılmadı**.

---

## 1. Kod Tabanı Firebase Envanteri

### 1.1. Bağımlılıklar ve Yapılandırma
* `pubspec.yaml`: `firebase_core: ^3.15.2`, `firebase_auth: ^5.7.0`, `cloud_firestore: ^5.6.12`
* `firestore.rules`: `mechanics`, `users/{userId}/favoriteMechanics`, `serviceRequests`, `serviceOffers`, `valetReservations`, `transportReservations`, `vehicles`, `vehicles/{vehicleId}/maintenance_records` kuralları.

### 1.2. Modül Bazında Dosya Listesi

| Modül | Data / Model / Repository | Presentation / Ekranlar | Kullanılan Firebase API |
| :--- | :--- | :--- | :--- |
| **Vehicle** | `lib/features/vehicle/data/vehicle_model.dart`<br>`lib/features/vehicle/data/vehicle_repository.dart` | `lib/features/home/presentation/home_screen.dart`<br>`lib/features/garage/presentation/garage_screen.dart`<br>`lib/features/vehicle/presentation/add_vehicle_screen.dart`<br>`lib/features/vehicle/presentation/vehicle_details_screen.dart`<br>`lib/features/vehicle/presentation/vehicle_selection_screen.dart`<br>`lib/features/vehicle/presentation/maintenance_passport_card.dart` | `Firebase.app()`, `FirebaseAuth.instance.currentUser?.uid`, `FirebaseFirestore.instance.collection('vehicles')`, `WriteBatch`, `FieldValue.serverTimestamp()`, `Timestamp` |
| **Maintenance** | `lib/features/vehicle/data/maintenance_record.dart`<br>`lib/features/vehicle/data/maintenance_repository.dart` | `lib/features/vehicle/presentation/vehicle_details_screen.dart`<br>`lib/features/vehicle/presentation/maintenance_passport_card.dart` | `Firebase.app()`, `FirebaseAuth.instance.currentUser?.uid`, `vehicles/{vehicleId}/maintenance_records` alt koleksiyonu, `Timestamp` |
| **Mechanic & Favorites** | `lib/features/mechanics/data/mechanic_model.dart`<br>`lib/features/mechanics/data/mechanic_repository.dart` | `lib/features/mechanics/presentation/mechanics_discovery_screen.dart`<br>`lib/features/mechanics/presentation/mechanic_profile_screen.dart`<br>`lib/features/mechanics/presentation/saved_mechanics_screen.dart` | `Firebase.app()`, `FirebaseAuth.instance.currentUser?.uid`, `collection('mechanics')`, `users/{uid}/favoriteMechanics/{mechanicId}` |
| **Service Request / Quote** | `lib/features/requests/data/service_request_model.dart`<br>`lib/features/requests/data/service_request_repository.dart` | `lib/features/requests/presentation/requests_screen.dart`<br>`lib/features/requests/presentation/service_request_screen.dart`<br>`lib/features/quotes/presentation/quote_comparison_screen.dart` | `Firebase.app()`, `FirebaseAuth.instance.currentUser?.uid`, `collection('serviceRequests')`, `collection('serviceOffers')`, `WriteBatch` |
| **Valet & Transport** | `lib/features/valet/data/valet_model.dart`<br>`lib/features/valet/data/valet_repository.dart` | `lib/features/valet/presentation/valet_reservation_screen.dart`<br>`lib/features/valet/presentation/valet_reservations_screen.dart`<br>`lib/features/valet/presentation/transport_reservation_screen.dart`<br>`lib/features/valet/presentation/demo_valet_flow.dart` (`Firebase.apps.isEmpty`) | `Firebase.app()`, `FirebaseAuth.instance.currentUser?.uid`, `collection('valetReservations')`, `collection('transportReservations')`, `Timestamp` |

---

## 2. Modül Bazında Şema, RPC, Storage ve Auth/RLS Eşleştirmesi

### 2.1. Vehicle (`vehicles`)
* **Mevcut Firebase:** `vehicles/{vehicleId}` (`ownerUid`, `brand`, `model`, `modelYear`, `plate`, `fuelType`, `transmission`, `engine`, `mileage`, `isDefault`, `lastMaintenanceDate`, `lastMaintenanceMileage`, `nextMaintenanceDate`, `nextMaintenanceMileage`, `inspectionDueDate`, `insuranceDueDate`, `cascoDueDate`, `createdAt`, `updatedAt`).
* **Hedef Supabase:** `public.vehicles` (`owner_id uuid`, `brand`, `model`, `model_year smallint`, `plate`, `fuel_type`, `transmission`, `engine`, `mileage integer`, `is_default boolean`, `last_maintenance_at`, `last_maintenance_mileage`, `next_maintenance_at`, `next_maintenance_mileage`, `inspection_due_at`, `insurance_due_at`, `casco_due_at`).
* **Uyumsuzluk ve Notlar:**
  * `modelYear` Firestore'da `string`, Supabase'de `smallint` (`1886..2200`). ETL sırasında parse ve doğrulama gerekir.
  * Tek varsayılan araç kuralı Supabase'de partial unique index (`vehicles_one_default_per_owner`) ile DB seviyesinde zorunlu; istemcide batch yerine atomik RPC veya sıralı update gerekir.
  * `ownerUid` (Firebase string) → `owner_id` (`auth.users.id` UUID).

### 2.2. Maintenance (`maintenance_records`)
* **Mevcut Firebase:** `vehicles/{vehicleId}/maintenance_records/{recordId}` (`category`, `date`, `mileage`, `description`, `serviceName`, `cost`, `documentUrl`, `createdAt`). Ayrıca `MaintenanceRepository.addRecord` üstteki `vehicles` dokümanının `lastMaintenanceDate`/`lastMaintenanceMileage` alanlarını istemciden güncelliyor.
* **Hedef Supabase:** `public.maintenance_records` (`vehicle_id uuid`, `category`, `serviced_at`, `mileage`, `description`, `service_provider_name`, `cost numeric(12,2)`, `currency char(3)`), `public.maintenance_reminders` ve belge dosyaları için `public.vehicle_documents` + private bucket `sanai360-vehicle-documents`.
* **Uyumsuzluk ve Notlar:**
  * `documentUrl` artık düz public URL olmamalı; `sanai360-vehicle-documents` private bucket'ına yüklenip `vehicle_documents` tablosuna metadata yazılmalı, okuma signed URL ile yapılmalı.
  * `last_maintenance_at` / `last_maintenance_mileage` güncellemesi DB trigger veya RPC içine alınarak tutarsızlık önlenmeli.

### 2.3. Mechanic & Favorites (`mechanics`, `favoriteMechanics`)
* **Mevcut Firebase:** `mechanics/{mechanicId}` (herkese açık okuma, yazma kapalı) ve `users/{uid}/favoriteMechanics/{mechanicId}`.
* **Hedef Supabase:** `public.mechanic_profiles` + `public.businesses` (işletme/usta profili) ve `public.mechanic_favorites` (`user_id`, `mechanic_id` → `mechanic_profiles.id`).
* **Uyumsuzluk ve Notlar:**
  * Firestore `MechanicModel` alanları (`address`, `categories`, `services`, `rating`, `reviewCount`, `distanceKm`, `startingPrice`, `verified`, `isOpen`) Supabase'deki `mechanic_profiles` + `businesses` tablolarının birleşiminden okunmalı; eksik özet/puan alanları için view veya RPC tanımlanmalı.
  * `mechanic_favorites.mechanic_id` `uuid` FK olduğu için Firestore'daki string ID'ler UUID'ye eşlenmeden favori kaydı aktarılamaz.

### 2.4. Service Request & Quote (`serviceRequests`, `serviceOffers`)
* **Mevcut Firebase:** `serviceRequests/{requestId}` (`userUid`, `vehicleId`, `serviceCategory`, `description`, `photoUrls`, `preferredDate`, `timeSlot`, `mechanicIds`, `deliveryPreference`, `status`, `selectedOfferId`) ve `serviceOffers/{offerId}` (`requestId`, `mechanicId`, `amount`, `status`). İstemci `acceptOffer` içinde `WriteBatch` ile teklifleri ve talebi doğrudan güncelliyor.
* **Hedef Supabase:**
  * Tablolar: `public.service_categories`, `public.service_requests`, `public.service_request_photos`, `public.service_request_business_matches`, `public.service_quotes`, `public.service_jobs`
  * RPC'ler: `create_service_request` (veya eşdeğeri), `submit_service_request(p_request_id)`, `accept_service_quote(p_quote_id)` (atomik olarak seçilen teklifi `accepted`, diğerlerini `rejected`, talebi `accepted` yapar ve `service_jobs` kaydı açar).
  * Storage: `sanai360-service-request-media` (private bucket).
* **Uyumsuzluk ve Notlar:**
  * Firestore `mechanicIds` dizisi ve `request.auth.token.mechanicId` custom claim yaklaşımı Supabase'de yoktur; görünürlük `service_request_business_matches` + `business_members` üzerinden RLS ile sağlanır.
  * `deliveryPreference`: Supabase'de `'self_drop_off' | 'valet'` ile kısıtlıdır; Firestore değerleri normalize edilmelidir.
  * İstemciden doğrudan `serviceOffers` / `serviceRequests` batch yazımı kaldırılıp `accept_service_quote` RPC'sine geçilmelidir.

### 2.5. Valet & Transport (`valetReservations`, `transportReservations`)
* **Mevcut Firebase:** `valetReservations/{reservationId}` (`userUid`, `vehicleId`, `serviceJobId`, `pickupAddress`, `dropoffAddress`, `scheduledAt`, `fee`, `status`, `assigneeId`, `pickupMileage`, `returnMileage`, `pickupPhotos`, `returnPhotos`, `keyHandedOver`, `customerConfirmed`) ve `transportReservations/{reservationId}`.
* **Hedef Supabase:** `public.inspection_valet_requests`, `public.valet_assignments`, `public.vehicle_handover_records`, `public.partner_service_photos`, `public.towing_requests` (veya servis/taşıma vale akışı için ek tablo/kolonlar).
* **Uyumsuzluk ve Notlar:**
  * Mevcut Supabase şemasında `inspection_valet_requests` muayene odaklıdır; genel servis valesi ve `transportReservations` için ayrı bir `valet_reservations` / `transport_reservations` tablosu mu açılacağı yoksa mevcut `inspection_valet_requests` + `towing_requests` tablolarının mı genişletileceği karar verilmelidir.
  * `valet_assignments.driver_id` tekil/çoklu iş kuralı henüz netleşmemiştir (açık mimari karar).
  * `pickupPhotos` / `returnPhotos` URL listeleri `partner_service_photos` + private Storage bucket yapısına taşınmalıdır.

---

## 3. Kimlik Eşleme (Firebase UID ↔ Supabase `auth.users.id`), Çakışma ve Güvenlik Tasarımı

### 3.1. Kimlik Köprüsü (`public.legacy_identity_mappings`)
`202612180001_target_identity_business_vehicles.sql` içinde tanımlı `public.legacy_identity_mappings` tablosu bu amaçla hazırdır:
* **Anahtarlar:** `(source_provider='firebase', source_project_ref, source_uid)` tekil indeksi ve `(supabase_user_id, source_provider, source_project_ref)` tekil indeksi.
* **Güvenlik Kuralı:** Tabloda istemci RLS policy'si yoktur; Firebase UID asla doğrudan `auth.users.id` gibi kabul edilmez. Okuma/yazma yalnızca yetkili backend/migration servis rolü üzerinden yapılır.

### 3.2. E-posta Çakışması ve Yeniden Doğrulama Stratejisi
1. **Durum A — Yeni Supabase kullanıcısı:** Firebase kullanıcısı Supabase'de oturum açtığında (veya toplu Auth export/import sırasında `auth.admin.createUser` ile oluşturulduğunda), e-posta doğrulanmışsa (`email_verified = true`) `legacy_identity_mappings` kaydı oluşturulur.
2. **Durum B — Aynı e-posta ile mevcut Supabase hesabı:** Doğrudan otomatik birleştirme yapılmaz (account takeover riski). Kullanıcının Supabase'de aktif doğrulanmış oturumu + Firebase tarafında kanıtlanmış kimliği (ör. son geçerli Firebase ID token veya yeniden doğrulama akışı) doğrulandıktan sonra backend üzerinden `legacy_identity_mappings` satırı bağlanır.
3. **Durum C — E-postasız / yalnızca telefon veya anonim Firebase hesabı:** Telefon OTP ile Supabase `auth.users.phone` doğrulandıktan sonra eşlenir; anonim hesaplar taşınmaz.

### 3.3. Oturum Geçişi (Dual-Auth Dönemi)
* Geçiş süresince uygulama `SupabaseAuth` birincil oturumunu kullanır; geçiş tamamlanana kadar yalnızca henüz taşınmamış modüller için kontrollü okuma/fallback bırakılır.
* Kullanıcı bir kez Supabase ile giriş yaptığında backend'deki tek seferlik claim endpoint'i (doğrulanmış e-posta/telefon veya geçerli Firebase ID token ile) `legacy_identity_mappings` üzerinden eski verilerin `owner_id` / `customer_id` sahipliğini doğrular.

---

## 4. Veri Taşıma Sırası, Rollback ve Kademeli Modül Geçiş Planı

### 4.1. Veri Taşıma (ETL) Sırası
1. **Faz 0 — Hazırlık & Doğrulama:** Disposable/staging Supabase ortamında tüm migration'ların (`202612070001`..`202612270001`) uygulanması ve `pgTAP` (`target_schema.test.sql`) testlerinin geçmesi.
2. **Faz 1 — Kimlik ve Referans Verileri:**
   * `auth.users` + `public.profiles` + `public.legacy_identity_mappings` (Firebase Auth export üzerinden).
   * `public.service_categories`, `public.businesses`, `public.mechanic_profiles` (Firestore `mechanics` kataloğu → deterministic UUID v5 eşleme tablosu ile).
3. **Faz 2 — Kullanıcı Varlıkları:**
   * `public.vehicles` (`legacy_identity_mappings` üzerinden `owner_id` çözülerek).
   * `public.maintenance_records` + `public.vehicle_documents` (varsa ekli belgeler private Storage bucket'ına kopyalanarak).
   * `public.mechanic_favorites`.
4. **Faz 3 — İşlem Kayıtları:**
   * `public.service_requests`, `public.service_request_photos`, `public.service_request_business_matches`, `public.service_quotes`.
   * `public.inspection_valet_requests` / `valet_assignments` / `vehicle_handover_records` (valet kararından sonra).
5. **Faz 4 — Doğrulama:** Kayıt sayıları, yetim FK kontrolleri, `NOT VALID` constraint'lerin (`VALIDATE CONSTRAINT`) doğrulanması.

### 4.2. Kademeli Modül Geçiş Sırası (Flutter Tarafı)
Her modül ayrı PR/özellik bayrağı ile geçirilir; bir önceki doğrulanmadan sonraki adıma geçilmez:
1. **Aşama 1 — `Mechanic` & `Favorites`:** Salt-okunur katalog + düşük riskli favori yazımı (`mechanic_profiles`, `mechanic_favorites`).
2. **Aşama 2 — `Vehicle` & `Maintenance`:** `vehicles`, `maintenance_records` ve `sanai360-vehicle-documents` Storage entegrasyonu (Home ve Garaj ekranları).
3. **Aşama 3 — `Service Request` & `Quote`:** `create_service_request`, `submit_service_request`, `accept_service_quote` RPC'leri + `service_tracking` ile uçtan uca bağlama.
4. **Aşama 4 — `Valet` & `Transport`:** Açık şema/iş kuralı (`valet_assignments.driver_id` ve genel vale tablosu) netleştirildikten sonra geçiş.
5. **Aşama 5 — Temizlik (En Son):** Tüm modüller production'da doğrulandıktan sonra `firebase_core`, `firebase_auth`, `cloud_firestore` ve `firestore.rules` kaldırılır.

### 4.3. Rollback Planı
* **Uygulama katmanı:** Geçiş yapılan her modülde eski Firebase repository sınıfı korunur; özellik bayrağı (`useSupabaseVehicles` vb.) kapatılarak anında Firebase okumasına dönülebilir.
* **Veritabanı katmanı:** Yeni veri Supabase'e yazılmaya başlandıktan sonra rollback gerekirse, kesinti penceresinde yeni oluşturulan kayıtların Firestore'a geri yazılması yerine modül bazlı cutover penceresi kısa tutulur; ETL scriptleri idempotent (`on conflict do update` / mapping tablosu) tasarlanır.
* **Kısıtlama:** Production Supabase'e açık kullanıcı onayı olmadan migration veya veri yazımı yapılmaz.
