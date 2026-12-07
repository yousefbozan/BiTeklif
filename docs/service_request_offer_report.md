# King Auto — Servis talebi ve teklif akışı

## Tamamlanan ekranlar

- 7 adımlı servis talebi formu: araç, hizmet, açıklama, tarih/saat, servis yönlendirmesi, teslim tercihi ve onay.
- Araç yoksa garaja/araç ekleme ekranına yönlendirme.
- Geçmiş tarih seçimini engelleyen tarih seçici.
- Talep listesi ve talep durumları.
- Gerçek Firebase tekliflerini puan, fiyat ve süreye göre karşılaştırma.
- Teklif kabulü için kullanıcı onayı.
- Teklif reddetme.
- Kabul edilen teklifin talebe bağlanması ve diğer tekliflerin `notSelected` durumuna geçirilmesi.

## Veri modelleri

`serviceRequests/{requestId}`:

`userUid`, `vehicleId`, `serviceCategory`, `description`, `photoUrls`, `preferredDate`, `timeSlot`, `mechanicIds`, `deliveryPreference`, `status`, `selectedOfferId`, `createdAt`.

`serviceOffers/{offerId}`:

`requestId`, `mechanicId`, `mechanicName`, `mechanicRating`, `reviewCount`, `price`, `durationMinutes`, `description`, `validUntil`, `status`.

## Güvenlik

- Kullanıcı yalnızca kendi taleplerini okuyabilir, güncelleyebilir ve silebilir.
- İşletme yalnızca özel `mechanicId` claim’i ile kendisine yönlendirilen talepleri görebilir.
- İşletme yalnızca kendi teklifini oluşturabilir/güncelleyebilir.
- Teklif kabulü client tarafında doğrudan başarı sayılmaz; repository mevcut talep sahibini ve önceki kabul durumunu kontrol eder, batch ile talep ve tüm teklif durumlarını günceller.
- Kurallar [firestore.rules](../firestore.rules) içinde tanımlıdır.

## Eksik yapılandırmalar

- Firebase Android yapılandırması yoksa sahte talep veya teklif oluşturulmaz.
- Firebase Cloud Messaging mevcut değil; bildirimler için `firebase_messaging`, token kaydı ve Cloud Function altyapısı ayrıca gerekir.
- Firebase Storage/image picker mevcut olmadığından fotoğraf yükleme pasif bırakıldı; sahte fotoğraf URL’si üretilmedi.
- Vale seçeneği yalnızca veri alanı ve sonraki modüle bağlantı olarak hazırlandı.
- İşletme paneli bu aşamada geliştirilmedi; teklif oluşturma kuralları hazırlandı.

## Doğrulama

VS Code problem taramasında servis talebi, teklif ve router dosyalarında hata bulunmadı. Flutter SDK PATH üzerinde olmadığı için `flutter pub get`, `flutter analyze` ve `flutter test` çalıştırılamadı.

## Çalıştırma

```powershell
cd C:\Users\User\Downloads\king_auto_flutter\king_auto_flutter
flutter pub get
flutter run
```
