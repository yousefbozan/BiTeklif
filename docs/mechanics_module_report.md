# King Auto — Usta keşfi ve servis profilleri

## Tamamlananlar

- Gerçek Flutter widget’larıyla usta keşif ekranı.
- Firebase `mechanics` koleksiyonundan servis listeleme.
- Servis adı, kategori, hizmet ve adres üzerinde arama.
- Kategori, minimum puan ve açık servis filtreleri.
- Yüksek puan, fiyat, mesafe ve değerlendirme sayısına göre sıralama.
- Servis kartı ve detay profil ekranı.
- Logo/kapak görseli varsa gösterme; yoksa kontrollü ikon boş durumu.
- Adres, telefon, çalışma durumu, kategoriler ve hizmetler için eksik alanları gizleme.
- Kullanıcı hesabına özel favori ekleme/çıkarma ve favori listesi.
- Ana sayfa Usta Keşfet bağlantısı mevcut `/screen/07` rotasına bağlıdır.

## Firebase modeli

`mechanics/{mechanicId}`: `name`, `logoUrl`, `coverUrl`, `address`, `phone`, `latitude`, `longitude`, `categories`, `services`, `rating`, `reviewCount`, `startingPrice`, `distanceKm`, `isOpen`, `verified`, `gallery`, `hours`.

Favoriler: `users/{uid}/favoriteMechanics/{mechanicId}`. Favori dokümanı `mechanicId` ve `createdAt` tutar.

İşletmeler istemci tarafından yazılamaz. Puan ve değerlendirme alanları yalnızca okunur; istemci puan ortalaması üretmez.

## Eksik yapılandırmalar

- Projede Firebase Android yapılandırması yoksa servis listesi sahte veri göstermeden hata/boş durumuna düşer.
- Harita/konum paketi ve harita API anahtarı mevcut değil; bu aşamada sahte mesafe veya konum üretilmez. `distanceKm` yalnızca Firebase’de gerçek veri varsa gösterilir.
- `startingPrice` yoksa fiyat sıralaması bilinmeyen kayıtları en sona taşır.

## Test

`test/mechanic_repository_test.dart` arama, filtreleme ve varsayılan puan sıralamasını kapsar. Flutter SDK bu ortamın PATH’inde bulunmadığı için `flutter pub get`, `flutter analyze` ve `flutter test` çalıştırılamadı.
