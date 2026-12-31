import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_state_view.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import 'mechanic_card.dart';

class SavedMechanicsScreen extends StatefulWidget {
  const SavedMechanicsScreen({super.key});

  @override
  State<SavedMechanicsScreen> createState() => _SavedMechanicsScreenState();
}

class _SavedMechanicsScreenState extends State<SavedMechanicsScreen> {
  final _repository = MechanicRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Favori ustalar',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        description: 'Favori ustalarınızı görmek için giriş yapın.',
        builder: (_) => AsyncLoader<List<MechanicModel>>(
          load: _repository.fetchMechanics,
          builder: (context, all, _) => LiveStream<Set<String>>(
            create: _repository.favoriteIds,
            builder: (context, ids) {
              final saved = all.where((item) => ids.contains(item.id)).toList();
              if (saved.isEmpty) {
                return AppStateView(
                  icon: Icons.favorite_border_rounded,
                  title: 'Henüz favori ustanız yok',
                  description:
                      'Beğendiğiniz ustaları kalp simgesiyle buraya ekleyin.',
                  actionLabel: 'Ustaları keşfet',
                  onAction: () => context.push('/screen/07'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: saved.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => MechanicCard(
                  mechanic: saved[index],
                  onTap: () => context.push('/screen/34?id=${saved[index].id}'),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
