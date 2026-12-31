import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import 'mechanic_card.dart';

class MechanicProfileScreen extends StatefulWidget {
  const MechanicProfileScreen({super.key, required this.mechanicId});

  final String mechanicId;

  @override
  State<MechanicProfileScreen> createState() => _MechanicProfileScreenState();
}

class _MechanicProfileScreenState extends State<MechanicProfileScreen> {
  final _repository = MechanicRepository();
  StreamSubscription<Set<String>>? _favorites;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _favorites = _repository.favoriteIds().listen(
      (ids) {
        if (mounted) setState(() => _favorite = ids.contains(widget.mechanicId));
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _favorites?.cancel();
    super.dispose();
  }

  Future<void> _toggleFavorite() async {
    final next = !_favorite;
    setState(() => _saving = true);
    try {
      await _repository.setFavorite(widget.mechanicId, next);
      if (mounted) setState(() => _favorite = next);
    } catch (error) {
      if (mounted) {
        showMessage(context,
            friendlyError(error, fallback: 'Favoriler güncellenemedi.'));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/07'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Servis profili',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: _favorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
            onPressed: _saving ? null : _toggleFavorite,
            icon: Icon(
              _favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _favorite ? Colors.red : AppColors.navy,
            ),
          ),
        ],
      ),
      body: AsyncLoader<MechanicModel?>(
        load: () => _repository.fetchMechanic(widget.mechanicId),
        builder: (context, mechanic, _) => mechanic == null
            ? const AppStateView(
                icon: Icons.person_off_outlined,
                title: 'Usta profili yayında değil',
                description: 'Bu profil kaldırılmış veya pasif olabilir.',
              )
            : _content(context, mechanic),
      ),
    );
  }

  Widget _content(BuildContext context, MechanicModel mechanic) {
    const heading = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
      children: [
        Row(
          children: [
            const MechanicIconBox(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mechanic.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (mechanic.businessName != null)
                    Text(mechanic.businessName!,
                        style: const TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (mechanic.verified)
              const Icon(Icons.verified_rounded, color: AppColors.blue),
          ],
        ),
        const SizedBox(height: 14),
        _InfoRow(
          icon: Icons.star_border_rounded,
          text: mechanic.rating == null
              ? 'Henüz değerlendirme yok'
              : '${mechanic.rating!.toStringAsFixed(1)} puan • '
                  '${mechanic.reviewCount ?? 0} değerlendirme',
        ),
        if (mechanic.address != null)
          _InfoRow(icon: Icons.location_on_outlined, text: mechanic.address!),
        if (mechanic.yearsExperience != null)
          _InfoRow(
              icon: Icons.workspace_premium_outlined,
              text: '${mechanic.yearsExperience} yıl deneyim'),
        if (mechanic.startingPrice != null)
          _InfoRow(
              icon: Icons.payments_outlined,
              text: '${formatPrice(mechanic.startingPrice!)} başlangıç fiyatı'),
        if (mechanic.isOpen != null)
          _InfoRow(
              icon: Icons.schedule_outlined,
              text: mechanic.isOpen! ? 'Şu an açık' : 'Şu an kapalı'),
        if ((mechanic.bio ?? '').isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('Hakkında', style: heading),
          const SizedBox(height: 8),
          Text(mechanic.bio!, style: const TextStyle(height: 1.45)),
        ],
        if (mechanic.categories.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('Uzmanlık alanları', style: heading),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in mechanic.categories) Chip(label: Text(item))
            ],
          ),
        ],
        const SizedBox(height: 18),
        const Text('Çalışma saatleri', style: heading),
        const SizedBox(height: 8),
        if (mechanic.hours.isEmpty)
          const Text('İşletme çalışma saatlerini henüz paylaşmamış.',
              style: TextStyle(color: AppColors.textSecondary))
        else
          for (final day in mechanic.hours.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(day.key)),
                  Text(day.value,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: mechanic.businessId == null
              ? null
              : () => context.push('/screen/09?business=${mechanic.businessId}'),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('Servis talebi oluştur'),
        ),
        if (mechanic.businessId == null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Bu usta şu anda aktif bir işletmeye bağlı olmadığı için talep alamıyor.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.push('/screen/30?mechanic=${mechanic.id}'),
          icon: const Icon(Icons.reviews_outlined),
          label: const Text('Değerlendirmeleri görüntüle'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: const TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      );
}
