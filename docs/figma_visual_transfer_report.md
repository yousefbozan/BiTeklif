# King Auto - Figma Görsel Aktarım Raporu

## Durum özeti

- Rapor tarihi: 2026-12-04
- Tasarım dosyası: `rUvVrFGvFnXhPU7OZm3mbb`
- Mobil referans ölçüsü: 390x844
- Onaylanan yüzey rengi: `#F4F6FA`
- Figma'nın mevcut Browser/Editor görünümüne erişildi.
- Figma MCP/Dev Mode araçları bu oturumda kullanılamadı.
- Otomatik görsel, ölçü ve asset aktarımı yapılmadı.
- 77 rota listesinde ana sayfa hariç 76 rota genel kataloğa bağlıdır.
- Ana sayfa kısmi Flutter iskeletidir; birebir Figma aktarımı değildir.

## Route ve dosya eşleşmesi

| Figma ekran adı | Flutter route | Dart dosyası | Görsel aktarım | Animasyon | Etkileşim | Asset durumu |
|---|---|---|---|---|---|---|
| 01 - Açılış | `/screen/01` | `screen_catalog.dart` | Placeholder - görsel aktarılmadı | Belirsiz | Temel geri/ana sayfa bağlantısı | Eksik |
| 02 - Giriş yapma | `/screen/02` | `screen_catalog.dart` | Placeholder - görsel aktarılmadı | Belirsiz | Sınırlı | Eksik |
| 03 - Kayıt olma | `/screen/03` | `screen_catalog.dart` | Placeholder - görsel aktarılmadı | Belirsiz | Sınırlı | Eksik |
| 04 - Şifre işlemleri | `/screen/04` | `screen_catalog.dart` | Placeholder - görsel aktarılmadı | Belirsiz | Sınırlı | Eksik |
| 05 - Ana sayfa | `/` | `home_screen.dart` | Kısmi iskelet | YOK | Bildirim, araç ekleme, konum, hizmet, ustalar, garaj, vale | Logo, görseller, gerçek ikon seti ve Figma kartları eksik |
| 06 - Araç ekleme | `/screen/06` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel geri/ana sayfa bağlantısı | Eksik |
| 07 - Araç bilgileri | `/screen/07` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 08 - Araç garajı | `/screen/08` | `screen_catalog.dart` | Placeholder | Belirsiz | Alt gezinme bağlantısı | Eksik |
| 09 - Araç detayları | `/screen/09` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 10 - Araç servis geçmişi | `/screen/10` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 11 - Vale hizmeti | `/screen/11` | `screen_catalog.dart` | Placeholder | Belirsiz | Ana sayfa bağlantısı | Eksik |
| 12 - Araç teslim alma | `/screen/12` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 13 - Araç teslim etme | `/screen/13` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 14 - Çekici talebi | `/screen/14` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 15 - Oto yıkama | `/screen/15` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 16 - Yol yardım | `/screen/16` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 17 - Ekspertiz | `/screen/17` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 18 - Fenni muayene | `/screen/18` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 19 - AI araç asistanı | `/screen/19` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Ses varlıkları ve AI durumu eksik |
| 20 - AI arıza danışmanı | `/screen/20` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 21 - Taleplerim | `/screen/21` | `screen_catalog.dart` | Placeholder | Belirsiz | Alt gezinme bağlantısı | Eksik |
| 22 - Servis talebi | `/screen/22` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 23 - İşletme teklifleri | `/screen/23` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 24 - Teklif karşılaştırma | `/screen/24` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 25 - Teklif onayı | `/screen/25` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 26 - Onarım süreci | `/screen/26` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 27 - Ek işlem onayı | `/screen/27` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 28 - İşlem geçmişi | `/screen/28` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 29 - Dijital fatura | `/screen/29` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 30 - Ödeme ve işlem özeti | `/screen/30` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 31 - Değerlendirme yaz | `/screen/31` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 32 - Yorumlar | `/screen/32` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Profil görselleri eksik |
| 33 - Usta listeleme | `/screen/33` | `screen_catalog.dart` | Placeholder | Belirsiz | Alt gezinme bağlantısı | Eksik |
| 34 - Usta profili | `/screen/34` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 35 - Usta puanları | `/screen/35` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 36 - Fiyata göre sıralama | `/screen/36` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 37 - Filtreler | `/screen/37` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 38 - Mesajlaşma | `/screen/38` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 39 - Bildirimler | `/screen/39` | `screen_catalog.dart` | Placeholder | Belirsiz | Ana sayfa butonu ile açılır | Eksik |
| 40 - Araç seçimi | `/screen/40` | `screen_catalog.dart` | Placeholder | Belirsiz | Konum pilleri ile açılır | Eksik |
| 41 - Hizmet seçimi | `/screen/41` | `screen_catalog.dart` | Placeholder | Belirsiz | Arama ve hizmet kartı ile açılır | Eksik |
| 42 - Sorun açıklaması | `/screen/42` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 43 - Servis tarihi | `/screen/43` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 44 - Fotoğraf ekle | `/screen/44` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 45 - Usta seçimi | `/screen/45` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 46 - Teslim seçeneği | `/screen/46` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 47 - Yorum düzenle | `/screen/47` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 48 - Değerlendirme alındı | `/screen/48` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 49 - Clio detayları | `/screen/49` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 50 - Yardım merkezi | `/screen/50` | `screen_catalog.dart` | Placeholder | Belirsiz | Alt gezinme profil bağlantısı | Eksik |
| 51 - Ödeme yöntemleri | `/screen/51` | `screen_catalog.dart` | Figma çerçeve adı doğrulandı; görsel aktarılmadı | Belirsiz | Temel | Eksik |
| 52 - Bildirim tercihleri | `/screen/52` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 53 - İşletme bildir | `/screen/53` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 54 - Randevularım | `/screen/54` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 55 - İşlem tamamlandı | `/screen/55` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 56 - Araç eklendi | `/screen/56` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 57 - Mesajlaşma | `/screen/57` | `screen_catalog.dart` | Çerçeve seçildi; görsel aktarılmadı | Belirsiz | Temel | Eksik |
| 58 - Filtreler | `/screen/58` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 59 - İstinye Garage profili | `/screen/59` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 60 - Ayazağa Otomotiv profili | `/screen/60` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 61 - Kayıtlı ustalar | `/screen/61` | `screen_catalog.dart` | Placeholder | Belirsiz | Ana sayfa kartı ile açılır | Eksik |
| 62 - Google ile giriş | `/screen/62` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Google ikon asset'i eksik |
| 63 - AI araç tanımlama | `/screen/63` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 64 - AI arıza danışmanı | `/screen/64` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | AI görsel/ses assetleri eksik |
| 65 - Usta sıralama | `/screen/65` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 66 - Anlaşmalı hizmetler | `/screen/66` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 67 - Çekici talebi | `/screen/67` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 68 - Oto yıkama rezervasyonu | `/screen/68` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 69 - Fenni muayene vale | `/screen/69` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 70 - Dijital fatura | `/screen/70` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 71 - İşletme paneli | `/screen/71` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 72 - Sözleşme ve sorumluluk | `/screen/72` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 73 - Pazarlama performansı | `/screen/73` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Grafik varlıkları eksik |
| 74 - King Auto kurumsal kimlik | `/screen/74` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Logo/kurumsal assetler eksik |
| 75 - İşletme paneli - Detaylı | `/screen/75` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Eksik |
| 76 - Yönetici paneli | `/screen/76` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Grafik ve avatar varlıkları eksik |
| 77 - King Auto marka kimliği ve logo sistemi | `/screen/77` | `screen_catalog.dart` | Placeholder | Belirsiz | Temel | Logo, ikon ve marka assetleri eksik |

## Ana sayfa gerçek tasarım eksikleri

Figma tasarımına birebir geçiş için mevcut dosyada eksik veya doğrulanmamış öğeler:

- Gerçek King Auto logosu ve üst navigasyon ölçüleri.
- Figma'daki kullanıcı profil kartı/görseli.
- Araç bilgisi görseli ve araç görseli.
- Hizmet kartlarının gerçek ikon seti.
- AI asistan kartının gerçek görseli ve animasyonu.
- Kampanya/bilgilendirme kartlarının gerçek içeriği ve görselleri.
- Yakın ustalar listesinin gerçek kart yapısı.
- Vale kartının gerçek görseli.
- Gerçek arka plan, gölge, border, spacing, typography ve radius değerleri.
- Tüm kart girişleri ve mikro etkileşim animasyonları.
- Figma prototipinin sayfa geçişleri ve easing değerleri.
- Alt navigasyonun seçili/varsayılan Figma görünümleri.

## Animasyon durumu

Figma prototip bağlantılarının MCP/Dev Mode ile okunabildiği doğrulanmadığı için hiçbir süre/easing belirlenmedi.

Gereken animasyon analizi alanları:

| Tetikleyici | Başlangıç | Bitiş | Süre | Easing | Yön | Mevcut Flutter durumu |
|---|---|---|---|---|---|---|
| Sayfa açılışı | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | GoRouter varsayılan geçişi |
| Kart girişleri | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Uygulanmadı |
| Buton basma | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Varsayılan Material |
| Modal/bottom sheet | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Uygulanmadı |
| AI asistanı | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Uygulanmadı |
| Alt gezinme | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Varsayılan NavigationBar |
| Sayfa geçişleri | Belirsiz | Belirsiz | Belirsiz | Belirsiz | Belirsiz | GoRouter varsayılan geçişleri |

## Ana sayfa export listesi

390x844 Figma frame'i dışa aktarılmalı:

- `home/01_home_full_390x844.png`
- `home/02_appbar_logo.png`
- `home/03_profile_area.png`
- `home/04_vehicle_card_empty.png`
- `home/05_vehicle_card_with_data.png`
- `home/06_service_grid.png`
- `home/07_nearby_mechanics.png`
- `home/08_ai_assistant_card.png`
- `home/09_campaign_card.png`
- `home/10_valet_banner.png`
- `home/11_bottom_navigation_default.png`
- `home/12_bottom_navigation_selected.png`

## Gerekli SVG/ikon varlıkları

- `king_auto_logo.svg`
- Bildirim ikonu
- Konum ikonu
- Profil ikonu
- Araç ekleme ikonu
- AI asistan ikonu
- Oto tamir ikonu
- Kaporta/boya ikonu
- Lastik ikonu
- Oto elektrik ikonu
- Oto yıkama ikonu
- Çekici ikonu
- Ekspertiz ikonu
- Periyodik bakım ikonu
- Usta ikonu
- Garaj ikonu
- Vale anahtar ikonu
- İşlem/fatura ikonu
- Alt gezinme 5 ikon seti

## Görseller

- Kullanıcı avatarı
- Araç görseli
- Usta/isletme logo görselleri
- AI asistan görseli
- Kampanya görselleri
- Vale görseli
- Marka arka plan görselleri

## Asset klasörleri

Proje şu anda hiçbir `assets/` klasörüne sahip değildir. Uygulama başlamadan önce oluşturulacak yapı:

```text
assets/
  images/
  icons/
  logos/
  animations/
  fonts/
```

## İlk uygulanacak iş sırası

1. Ana sayfa 390x844 full-frame PNG'sini export edip frame'e pixel referans olarak eklemek.
2. Ana sayfa parçalarını ayrı export etmek.
3. Tüm görsel ve animasyon değerlerini frame özelinde doğrulamak.
4. Logo ve SVG ikon setini export etmek.
5. Ana sayfa kaplamasını Figma piksel pozisyonlarına göre güncellemek.
6. Herhangi bir placeholder'dan gerçek ekran tasarımına geçmek.
7. 77 ekranı sırayla gerçek frame exportlarıyla birebir eşlemek.

## Sonuç

## Ana sayfa asset export durumu

- `06 · Ana sayfa` frame’i Figma’dan `390x844` PNG olarak dışa aktarıldı.
- Asset yolu: `assets/images/home_full_390x844.png`
- Dosya boyutu: 89.760 bayt
- `pubspec.yaml` altında `assets/images/` klasörü kaydedildi.
- [home_screen.dart](../lib/features/home/presentation/home_screen.dart) gerçek PNG’yi tam ekran arka plan olarak kullanır.
- Alt gezinme ve ana buton alanları mevcut GoRouter rotalarına şeffaf dokunma alanlarıyla bağlıdır.
- Görsel karşılaştırma referansı mevcut export’tur; ayrı logo, araç, profil, kampanya ve hizmet assetleri henüz dışa aktarılmadı.
- `flutter analyze`: sorun yok.
- `flutter test`: tüm testler geçti.

77 route mevcut ve proje testleri geçiyor. Ancak şu anda 77 ekranın tamamı gerçek Figma transferi değildir; ana sayfa kısmi iskelet, diğer ekranlar genel placeholder şablonudur. Bu rapor tamamlanmış ekran iddiasını temsil etmez.
