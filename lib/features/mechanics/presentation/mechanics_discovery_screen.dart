import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';

class MechanicsDiscoveryScreen extends StatefulWidget {
  const MechanicsDiscoveryScreen({super.key});
  @override State<MechanicsDiscoveryScreen> createState() => _MechanicsDiscoveryScreenState();
}

class _MechanicsDiscoveryScreenState extends State<MechanicsDiscoveryScreen> {
  final _repository = MechanicRepository();
  final _searchController = TextEditingController();
  late Future<List<MechanicModel>> _future;
  String? _category;
  bool _openOnly = false;
  MechanicSort _sort = MechanicSort.rating;
  double? _minimumRating;

  @override void initState() { super.initState(); _future = _repository.fetchMechanics(); }
  @override void dispose() { _searchController.dispose(); super.dispose(); }

  void _reload() => setState(() => _future = _repository.fetchMechanics());

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      leading: IconButton(onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back_ios_new_rounded)),
      title: const Text('Usta keşfet', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [IconButton(onPressed: () => context.push('/screen/61'), icon: const Icon(Icons.favorite_border_rounded))],
    ),
    body: FutureBuilder<List<MechanicModel>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return _StateView(title: 'Ustalar yüklenemedi', message: snapshot.error.toString(), action: 'Tekrar dene', onTap: _reload);
        final all = snapshot.data ?? const <MechanicModel>[];
        final categories = all.expand((item) => item.categories).toSet().toList()..sort();
        final mechanics = _repository.filterAndSort(all, query: _searchController.text, category: _category, minimumRating: _minimumRating, openOnly: _openOnly, sort: _sort);
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const Text('Size uygun servisleri bulun', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              const Text('Gerçek işletme verileri ve doğrulanmış puanlar.', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 18),
              TextField(controller: _searchController, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Servis, hizmet veya konum ara', prefixIcon: Icon(Icons.search_rounded))),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilterChip(label: const Text('Filtrele'), selected: _openOnly || _category != null || _minimumRating != null, onSelected: (_) => _showFilters(categories)),
                ActionChip(label: Text(_sortLabel), onPressed: _showSort),
                if (_openOnly) FilterChip(label: const Text('Şu an açık'), selected: true, onSelected: (_) => setState(() => _openOnly = false)),
              ]),
              const SizedBox(height: 18),
              if (mechanics.isEmpty) const _StateView(title: 'Uygun servis bulunamadı', message: 'Aramanızı veya filtrelerinizi değiştirin.', action: null),
              for (final mechanic in mechanics) Padding(padding: const EdgeInsets.only(bottom: 12), child: MechanicCard(mechanic: mechanic, onTap: () => context.push('/screen/34', extra: mechanic))),
            ],
          ),
        );
      },
    ),
  );

  String get _sortLabel => switch (_sort) { MechanicSort.rating => 'En yüksek puan', MechanicSort.price => 'En düşük fiyat', MechanicSort.distance => 'En yakın', MechanicSort.reviews => 'En çok değerlendirilen' };

  void _showSort() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: MechanicSort.values.map((sort) => ListTile(
            title: Text(_sortName(sort)),
            trailing: _sort == sort ? const Icon(Icons.check, color: AppColors.blue) : null,
            onTap: () { setState(() => _sort = sort); Navigator.pop(context); },
          )).toList(),
        ),
      ),
    );
  }

  String _sortName(MechanicSort sort) => switch (sort) {
    MechanicSort.rating => 'En yüksek puan',
    MechanicSort.price => 'En düşük fiyat',
    MechanicSort.distance => 'En yakın servis',
    MechanicSort.reviews => 'En çok değerlendirilen',
  };

  void _showFilters(List<String> categories) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Align(alignment: Alignment.centerLeft, child: Text('Filtreler', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Sadece açık servisler'), value: _openOnly, onChanged: (value) { setState(() => _openOnly = value); setSheetState(() {}); }),
              DropdownButtonFormField<String>(value: _category, decoration: const InputDecoration(labelText: 'Hizmet kategorisi'), items: [const DropdownMenuItem<String>(value: null, child: Text('Tümü')), ...categories.map((item) => DropdownMenuItem<String>(value: item, child: Text(item)))], onChanged: (value) { setState(() => _category = value); setSheetState(() {}); }),
              const SizedBox(height: 8),
              DropdownButtonFormField<double>(value: _minimumRating, decoration: const InputDecoration(labelText: 'Minimum puan'), items: const [DropdownMenuItem<double>(value: null, child: Text('Tümü')), DropdownMenuItem<double>(value: 4, child: Text('4 ve üzeri')), DropdownMenuItem<double>(value: 4.5, child: Text('4,5 ve üzeri'))], onChanged: (value) { setState(() => _minimumRating = value); setSheetState(() {}); }),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Uygula'))),
            ]),
          ),
        ),
      ),
    );
  }
}

class MechanicCard extends StatelessWidget {
  const MechanicCard({super.key, required this.mechanic, required this.onTap});
  final MechanicModel mechanic; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Card(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18), child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
    MechanicImageBox(url: mechanic.logoUrl, icon: Icons.home_repair_service_rounded), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(mechanic.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary))), if (mechanic.verified) const Icon(Icons.verified_rounded, size: 16, color: AppColors.blue)]), const SizedBox(height: 6), Text(mechanic.categories.join(' • '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)), const SizedBox(height: 8), Wrap(spacing: 10, children: [if (mechanic.rating != null) Text('★ ${mechanic.rating!.toStringAsFixed(1)} (${mechanic.reviewCount ?? 0})', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)), if (mechanic.distanceKm != null) Text('${mechanic.distanceKm!.toStringAsFixed(1)} km', style: const TextStyle(color: AppColors.textSecondary)), if (mechanic.isOpen != null) Text(mechanic.isOpen! ? 'Açık' : 'Kapalı', style: TextStyle(color: mechanic.isOpen! ? AppColors.success : Colors.red, fontWeight: FontWeight.w700))])])), const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary)]))));
}

class MechanicImageBox extends StatelessWidget { const MechanicImageBox({super.key, this.url, required this.icon}); final String? url; final IconData icon; @override Widget build(BuildContext context) => Container(width: 62, height: 62, decoration: BoxDecoration(color: const Color(0xFFEAF1FF), borderRadius: BorderRadius.circular(15)), child: url == null ? Icon(icon, color: AppColors.blue, size: 30) : ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(icon, color: AppColors.blue)))); }
class _StateView extends StatelessWidget { const _StateView({required this.title, required this.message, required this.action, this.onTap}); final String title; final String message; final String? action; final VoidCallback? onTap; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 50), child: Column(children: [const Icon(Icons.search_off_rounded, size: 52, color: AppColors.blue), const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)), if (action != null) ...[const SizedBox(height: 16), OutlinedButton(onPressed: onTap, child: Text(action!))]])); }
