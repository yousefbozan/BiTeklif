import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FigmaScreen {
  const FigmaScreen(this.number, this.title, this.route);

  final int number;
  final String title;
  final String route;
}

const figmaScreens = <FigmaScreen>[
  FigmaScreen(1, 'Açılış', '/screen/01'),
  FigmaScreen(2, 'Giriş yapma', '/screen/02'),
  FigmaScreen(3, 'Kayıt olma', '/screen/03'),
  FigmaScreen(4, 'Şifre işlemleri', '/screen/04'),
  FigmaScreen(5, 'Ana sayfa', '/'),
  FigmaScreen(6, 'Araç ekleme', '/screen/06'),
  FigmaScreen(7, 'Araç bilgileri', '/screen/07'),
  FigmaScreen(8, 'Araç garajı', '/screen/08'),
  FigmaScreen(9, 'Araç detayları', '/screen/09'),
  FigmaScreen(10, 'Araç servis geçmişi', '/screen/10'),
  FigmaScreen(11, 'Vale hizmeti', '/screen/11'),
  FigmaScreen(12, 'Araç teslim alma', '/screen/12'),
  FigmaScreen(13, 'Araç teslim etme', '/screen/13'),
  FigmaScreen(14, 'Çekici talebi', '/screen/14'),
  FigmaScreen(15, 'Oto yıkama', '/screen/15'),
  FigmaScreen(16, 'Yol yardım', '/screen/16'),
  FigmaScreen(17, 'Ekspertiz', '/screen/17'),
  FigmaScreen(18, 'Fenni muayene', '/screen/18'),
  FigmaScreen(19, 'AI araç asistanı', '/screen/19'),
  FigmaScreen(20, 'AI arıza danışmanı', '/screen/20'),
  FigmaScreen(21, 'Taleplerim', '/screen/21'),
  FigmaScreen(22, 'Servis talebi', '/screen/22'),
  FigmaScreen(23, 'İşletme teklifleri', '/screen/23'),
  FigmaScreen(24, 'Teklif karşılaştırma', '/screen/24'),
  FigmaScreen(25, 'Teklif onayı', '/screen/25'),
  FigmaScreen(26, 'Garajım', '/screen/26'),
  FigmaScreen(27, 'Araç detayları', '/screen/27'),
  FigmaScreen(28, 'Bakım geçmişi', '/screen/28'),
  FigmaScreen(29, 'Dijital fatura', '/screen/29'),
  FigmaScreen(30, 'Ödeme ve işlem özeti', '/screen/30'),
  FigmaScreen(31, 'Değerlendirme yaz', '/screen/31'),
  FigmaScreen(32, 'Yorumlar', '/screen/32'),
  FigmaScreen(33, 'Usta listeleme', '/screen/33'),
  FigmaScreen(34, 'Usta profili', '/screen/34'),
  FigmaScreen(35, 'Usta puanları', '/screen/35'),
  FigmaScreen(36, 'Fiyata göre sıralama', '/screen/36'),
  FigmaScreen(37, 'Filtreler', '/screen/37'),
  FigmaScreen(38, 'Mesajlaşma', '/screen/38'),
  FigmaScreen(39, 'Bildirimler', '/screen/39'),
  FigmaScreen(40, 'Araç seçimi', '/screen/40'),
  FigmaScreen(41, 'Hizmet seçimi', '/screen/41'),
  FigmaScreen(42, 'Sorun açıklaması', '/screen/42'),
  FigmaScreen(43, 'Servis tarihi', '/screen/43'),
  FigmaScreen(44, 'Fotoğraf ekle', '/screen/44'),
  FigmaScreen(45, 'Usta seçimi', '/screen/45'),
  FigmaScreen(46, 'Teslim seçeneği', '/screen/46'),
  FigmaScreen(47, 'Yorum düzenle', '/screen/47'),
  FigmaScreen(48, 'Değerlendirme alındı', '/screen/48'),
  FigmaScreen(49, 'Clio detayları', '/screen/49'),
  FigmaScreen(50, 'Yardım merkezi', '/screen/50'),
  FigmaScreen(51, 'Ödeme yöntemleri', '/screen/51'),
  FigmaScreen(52, 'Bildirim tercihleri', '/screen/52'),
  FigmaScreen(53, 'İşletme bildir', '/screen/53'),
  FigmaScreen(54, 'Randevularım', '/screen/54'),
  FigmaScreen(55, 'İşlem tamamlandı', '/screen/55'),
  FigmaScreen(56, 'Araç eklendi', '/screen/56'),
  FigmaScreen(57, 'Mesajlaşma', '/screen/57'),
  FigmaScreen(58, 'Filtreler', '/screen/58'),
  FigmaScreen(59, 'İstinye Garage profili', '/screen/59'),
  FigmaScreen(60, 'Ayazağa Otomotiv profili', '/screen/60'),
  FigmaScreen(61, 'Kayıtlı ustalar', '/screen/61'),
  FigmaScreen(62, 'Google ile giriş', '/screen/62'),
  FigmaScreen(63, 'AI araç tanımlama', '/screen/63'),
  FigmaScreen(64, 'AI arıza danışmanı', '/screen/64'),
  FigmaScreen(65, 'Usta sıralama', '/screen/65'),
  FigmaScreen(66, 'Anlaşmalı hizmetler', '/screen/66'),
  FigmaScreen(67, 'Çekici talebi', '/screen/67'),
  FigmaScreen(68, 'Oto yıkama rezervasyonu', '/screen/68'),
  FigmaScreen(69, 'Fenni muayene vale', '/screen/69'),
  FigmaScreen(70, 'Dijital fatura', '/screen/70'),
  FigmaScreen(71, 'İşletme paneli', '/screen/71'),
  FigmaScreen(72, 'Sözleşme ve sorumluluk', '/screen/72'),
  FigmaScreen(73, 'Pazarlama performansı', '/screen/73'),
  FigmaScreen(74, 'King Auto kurumsal kimlik', '/screen/74'),
  FigmaScreen(75, 'İşletme paneli · Detaylı', '/screen/75'),
  FigmaScreen(76, 'Yönetici paneli', '/screen/76'),
  FigmaScreen(77, 'King Auto marka kimliği ve logo sistemi', '/screen/77'),
];

class ScreenCatalogPage extends StatelessWidget {
  const ScreenCatalogPage(
      {super.key, required this.number, required this.title});

  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(title),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              height: 156,
              decoration: BoxDecoration(
                color: const Color(0xFF101B2D),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Center(
                child: Text(
                  '$number',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Bu ekranın tasarım state’leri mock veri ve geçerli kullanıcı etkileşimleriyle hazırlanmıştır.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Ana sayfaya dön'),
            ),
          ],
        ),
      ),
    );
  }
}
