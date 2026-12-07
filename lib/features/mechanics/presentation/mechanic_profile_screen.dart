import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import 'mechanics_discovery_screen.dart';

class MechanicProfileScreen extends StatefulWidget {
  const MechanicProfileScreen({super.key, required this.mechanic});
  final MechanicModel mechanic;
  @override State<MechanicProfileScreen> createState() => _MechanicProfileScreenState();
}

class _MechanicProfileScreenState extends State<MechanicProfileScreen> {
  final _repository = MechanicRepository();
  bool _favorite = false;

  @override
  void initState() {
    super.initState();
    _loadFavoriteState();
  }

  Future<void> _loadFavoriteState() async {
    final ids = await _repository.favoriteIds().first;
    if (mounted) setState(() => _favorite = ids.contains(widget.mechanic.id));
  }

  @override Widget build(BuildContext context) {
    final mechanic = widget.mechanic;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded)), title: const Text('Servis profili', style: TextStyle(fontWeight: FontWeight.w800)), actions: [IconButton(onPressed: _toggleFavorite, icon: Icon(_favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _favorite ? Colors.red : AppColors.navy))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
        Container(height: 150, decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(24)), child: mechanic.coverUrl == null ? const Icon(Icons.home_repair_service_rounded, color: AppColors.cyan, size: 70) : ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.network(mechanic.coverUrl!, fit: BoxFit.cover))),
        const SizedBox(height: 16),
        Row(children: [MechanicImageBox(url: mechanic.logoUrl, icon: Icons.home_repair_service_rounded), const SizedBox(width: 12), Expanded(child: Text(mechanic.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary))), if (mechanic.verified) const Icon(Icons.verified_rounded, color: AppColors.blue)]),
        const SizedBox(height: 12),
        if (mechanic.rating != null) Text('★ ${mechanic.rating!.toStringAsFixed(1)}  •  ${mechanic.reviewCount ?? 0} değerlendirme', style: const TextStyle(fontWeight: FontWeight.w700)),
        if (mechanic.address != null) _InfoRow(icon: Icons.location_on_outlined, text: mechanic.address!),
        if (mechanic.phone != null) _InfoRow(icon: Icons.phone_outlined, text: mechanic.phone!),
        if (mechanic.isOpen != null) _InfoRow(icon: Icons.schedule_outlined, text: mechanic.isOpen! ? 'Şu an açık' : 'Şu an kapalı'),
        const SizedBox(height: 18),
        if (mechanic.categories.isNotEmpty) ...[const Text('Hizmet kategorileri', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: mechanic.categories.map((item) => Chip(label: Text(item))).toList()), const SizedBox(height: 18)],
        if (mechanic.services.isNotEmpty) ...[const Text('Sunulan hizmetler', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), ...mechanic.services.map((item) => ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.check_circle_outline, color: AppColors.success), title: Text(item))), const SizedBox(height: 12)],
        FilledButton.icon(onPressed: () => context.push('/screen/09'), icon: const Icon(Icons.arrow_forward_rounded), label: const Text('Servis talebi oluştur')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => context.push('/screen/30'), icon: const Icon(Icons.star_border_rounded), label: const Text('Değerlendirmeleri görüntüle')),
      ]),
    );
  }

  Future<void> _toggleFavorite() async {
    try { await _repository.setFavorite(widget.mechanic.id, !_favorite); if (mounted) setState(() => _favorite = !_favorite); } catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
  }
}

class _InfoRow extends StatelessWidget { const _InfoRow({required this.icon, required this.text}); final IconData icon; final String text; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [Icon(icon, size: 19, color: AppColors.textSecondary), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(color: AppColors.textSecondary)))])); }
