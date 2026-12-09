import 'package:flutter/material.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/mechanics/data/service_demo_catalog.dart';
import 'package:king_auto/features/requests/presentation/demo_service_request_flow.dart';

/// Local UI-only offers. Never submitted to Firebase or a payment provider.
class DemoQuoteComparisonScreen extends StatefulWidget {
  const DemoQuoteComparisonScreen({
    super.key,
    required this.mechanicIds,
    required this.onNavigate,
    this.serviceCategory = 'Periyodik Bakım',
  });

  final Set<String> mechanicIds;
  final String serviceCategory;
  final ValueChanged<int> onNavigate;

  @override
  State<DemoQuoteComparisonScreen> createState() =>
      _DemoQuoteComparisonScreenState();
}

class _DemoQuoteComparisonScreenState extends State<DemoQuoteComparisonScreen> {
  Future<void> _select(_DemoQuote quote) async {
    final mechanicName = quote.id == 'demo-maslak'
        ? 'Maslak Oto Bosch Car Service'
        : quote.name;
    final returnHome = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DemoServiceRequestFlow(
          mechanicName: mechanicName,
          price: quote.price,
          serviceCategory: widget.serviceCategory,
        ),
      ),
    );
    if (!mounted) return;
    if (returnHome == true) widget.onNavigate(0);
  }

  @override
  Widget build(BuildContext context) {
    final offers = _demoQuotes
        .where((quote) => widget.mechanicIds.contains(quote.id))
        .toList();
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Teklifleri karşılaştır'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Text(
              'Aynı hizmet.\nNet bir karar.',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 30,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Golf · ${widget.serviceCategory} · '
              '${ServiceDemoCatalog.details[widget.serviceCategory] ?? "Servis + işçilik"}\n'
              'Fiyatlar KDV dahil tahmini toplamdır.',
              style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 8),
            const Text('Demo teklifler · Gerçek fiyat veya randevu değildir.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 16),
            if (offers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('Karşılaştırılacak örnek teklif yok.')),
              ),
            for (final quote in offers)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _QuoteCard(
                  quote: quote,
                  selected: false,
                  onSelect: () => _select(quote),
                ),
              ),
            const Text('Ödeme, kesin fiyat onayınızdan sonra alınır.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
        ),
      ),
      bottomNavigationBar: DemoMechanicNavigation(onSelected: widget.onNavigate),
    );
  }
}

/// Shared navigation for the demo discovery and comparison screens.
/// Index 1 is the active Services tab.
class DemoMechanicNavigation extends StatelessWidget {
  const DemoMechanicNavigation({super.key, required this.onSelected});
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => NavigationBar(
        selectedIndex: 1,
        height: 72,
        elevation: 0,
        backgroundColor: AppColors.white,
        indicatorColor: const Color(0xFFEAF1FF),
        onDestinationSelected: onSelected,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Ana Sayfa'),
          NavigationDestination(icon: Icon(Icons.handyman_outlined), label: 'Hizmetler'),
          NavigationDestination(icon: Icon(Icons.directions_car_outlined), label: 'Garajım'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Taleplerim'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), label: 'Profil'),
        ],
      );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.selected, required this.onSelect});
  final _DemoQuote quote;
  final bool selected;
  final VoidCallback onSelect;

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: Text(label,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14))),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: Text(value,
                style: const TextStyle(color: AppColors.textPrimary,
                    fontSize: 14, height: 1.3, fontWeight: FontWeight.w700))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(22),
          border: selected ? Border.all(color: AppColors.blue, width: 1.5) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(quote.name, style: const TextStyle(
                  color: AppColors.textPrimary, fontSize: 19, fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(quote.recommended ? 'ÖNERİLEN' : '✓ Onaylı',
                    style: TextStyle(color: quote.recommended ? AppColors.blue : AppColors.success,
                        fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 16),
            Text('${quote.price} ₺', style: const TextStyle(
                color: AppColors.blue, fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            _detail('Teslim süresi', quote.delivery),
            _detail('Müşteri puanı', quote.rating),
            _detail('Deneyim', quote.experience),
            _detail('Doğrulanmış geçmiş', quote.history),
            _detail('Mesafe', quote.distance),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: selected ? null : onSelect,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: Icon(selected ? Icons.check_circle_outline : Icons.arrow_forward_rounded,
                    size: 18),
                iconAlignment: IconAlignment.end,
                label: Text(selected ? 'Teklif seçildi' : 'Teklifi seç',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      );
}

class _DemoQuote {
  const _DemoQuote({required this.id, required this.name, required this.price,
    required this.delivery, required this.rating, required this.experience,
    required this.history, required this.distance, this.recommended = false});
  final String id, name, price, delivery, rating, experience, history, distance;
  final bool recommended;
}

const _demoQuotes = [
  _DemoQuote(id: 'demo-maslak', name: 'Maslak Oto', price: '4.250',
    delivery: '3 saat · Bugün', rating: '4,9 / 5', experience: '18 yıl',
    history: '1.240 iş', distance: '2,4 km', recommended: true),
  _DemoQuote(id: 'demo-istinye', name: 'İstinye Garage', price: '4.650',
    delivery: '4 saat · Yarın', rating: '4,8 / 5', experience: '12 yıl',
    history: '865 iş', distance: '3,1 km'),
  _DemoQuote(id: 'demo-ayazaga', name: 'Ayazağa Otomotiv', price: '3.950',
    delivery: '5 saat · Bugün', rating: '4,7 / 5', experience: '10 yıl',
    history: '710 iş', distance: '4,8 km'),
];
