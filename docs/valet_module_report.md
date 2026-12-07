# King Auto — Vale ve müşteri ulaşımı

## Tamamlananlar

- Vale rezervasyon formu: araç, alınacak adres, servis adresi, adres notu, telefon, tarih ve saat.
- Rezervasyonların kullanıcıya özel listelenmesi.
- Vale durum modeli: bekliyor, atandı, yola çıktı, adrese ulaştı, teslim alındı, servise götürülüyor, servise teslim edildi, geri teslim ve kullanıcıya teslim edildi durumları.
- Araç teslim alma doğrulaması: kilometre, anahtar teslimi ve fotoğraf alanları.
- Geri teslim doğrulaması: teslim kilometresi, fotoğraf alanları ve kullanıcı onayı.
- Müşteri ulaşım talebi formu ve Firebase kaydı.
- Servis talebi vale seçeneği ile vale rezervasyon rotasına bağlandı.

## Firebase modeli

`valetReservations/{reservationId}` alanları: `userUid`, `vehicleId`, `requestId`, `pickupAddress`, `pickupNote`, `contactPhone`, `serviceAddress`, `scheduledAt`, `fee`, `status`, `assigneeId`, `pickupMileage`, `returnMileage`, `pickupPhotos`, `returnPhotos`, `keyHandedOver`, `customerConfirmed`, `createdAt`, `updatedAt`.

`transportReservations/{reservationId}` alanları: `userUid`, `valetReservationId`, `destinationAddress`, `scheduledAt`, `estimatedFee`, `status`, `createdAt`.

## Güvenlik

- Kullanıcı yalnızca kendi rezervasyonlarını görebilir ve onaylayabilir.
- Vale görevlisi yalnızca kendi `valetId` claim’iyle atanmış işleri görebilir/güncelleyebilir.
- Rezervasyon durumları ve teslim doğrulamaları Firestore kurallarıyla sınırlandırılmıştır.
- Kurallar [firestore.rules](../firestore.rules) dosyasındadır.

## Eksik entegrasyonlar

- Harita/geolocator paketi ve API anahtarı yok; adres girişi manuel bırakıldı.
- Firebase Storage/image picker yok; fotoğraf URL alanları hazırlandı fakat sahte fotoğraf URL’si üretilmedi.
- Firebase Cloud Messaging yok; vale bildirimleri için FCM ve Cloud Functions gerekir.
- Vale görevlisi ataması/işletme paneli yok.
- Fiyatlandırma servisi yok. `fee: 0` gerçek ücret anlamına gelmez; ücretli rezervasyon yapılmadan talep kaydedilir ve fiyatlandırma beklediği açıkça gösterilir.
- Ulaşım sağlayıcısı yok; sürücü/araç ataması yapılmaz, yalnızca ulaşım talebi kaydedilir.

## Test

Statik VS Code problem taraması yeni vale dosyalarında hata göstermedi. `flutter pub get`, `flutter analyze` ve `flutter test` ortamda Flutter SDK PATH’te olmadığı için çalıştırılamadı.
