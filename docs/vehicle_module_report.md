# King Auto — Araç garajı ve araç yönetimi

## Ekranlar

- Garaj: kayıtlı araçlar, varsayılan rozeti, boş/yükleniyor/hata durumları.
- Araç ekleme: zorunlu alan doğrulama, Türkçe hata mesajları, marka/model/yıl/plaka/km, yakıt ve vites seçimleri.
- Araç seçimi: Firebase kullanıcısına ait araçlar ve varsayılan araç seçimi.
- Araç detayları: araç bilgileri, kilometre güncelleme, düzenleme, bakım geçmişi rotası ve onaylı silme.
- Araç eklendi: başarılı işlem geri bildirimi ve garaja dönüş.

## Veri modeli

`vehicles/{vehicleId}` dokümanı; `ownerUid`, `brand`, `model`, `modelYear`, `plate`, `fuelType`, `transmission`, `mileage`, `engineSize`, `imageUrl`, `isDefault`, `createdAt` ve `updatedAt` alanlarını taşır. `createdAt`/`updatedAt` Firestore server timestamp olarak yazılır.

## Firebase ve güvenlik

`VehicleRepository`, Firebase yapılandırması veya aktif kullanıcı yoksa hata üretir; sahte başarı/veri üretmez. Listeleme `ownerUid` sorgusuyla yapılır. Güncelleme, kilometre, varsayılan seçim ve silme öncesinde repository sahiplik kontrolü vardır.

`firestore.rules` yalnızca oturum açmış kullanıcının kendi araçlarını okumasına/değiştirmesine/silmesine izin verir; oluşturma ve güncellemede temel alan tiplerini ve değişmez `ownerUid` değerini doğrular.

## Değiştirilen dosyalar

- `lib/features/vehicle/data/vehicle_model.dart`
- `lib/features/vehicle/data/vehicle_repository.dart`
- `lib/features/vehicle/presentation/add_vehicle_screen.dart`
- `lib/features/vehicle/presentation/vehicle_details_screen.dart`
- `lib/features/home/presentation/home_screen.dart`
- `lib/core/router/app_router.dart`
- `firestore.rules`
- `docs/vehicle_module_report.md`

## Doğrulama

Bu çalışma ortamında Flutter/Dart SDK PATH üzerinde bulunmadığından `flutter pub get`, `flutter analyze` ve `flutter test` çalıştırılamadı. Firebase Android yapılandırması da proje içinde bulunmadığı için gerçek Firebase işlemleri ancak uygulama Firebase dosyaları eklendiğinde çalışır.

## Android

```powershell
cd C:\Users\User\Downloads\king_auto_flutter\king_auto_flutter
flutter pub get
flutter run
```
