import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import 'mechanics_discovery_screen.dart';

class SavedMechanicsScreen extends StatefulWidget {
  const SavedMechanicsScreen({super.key});
  @override State<SavedMechanicsScreen> createState() => _SavedMechanicsScreenState();
}

class _SavedMechanicsScreenState extends State<SavedMechanicsScreen> {
  final _repository = MechanicRepository();
  late Future<List<MechanicModel>> _future;
  @override void initState() { super.initState(); _future = _repository.fetchMechanics(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded)), title: const Text('Favori ustalar', style: TextStyle(fontWeight: FontWeight.w800))),
      body: StreamBuilder<Set<String>>(
        stream: _repository.favoriteIds(),
        builder: (context, favoriteSnapshot) => FutureBuilder<List<MechanicModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return const Center(child: Text('Favoriler yüklenemedi.'));
            final ids = favoriteSnapshot.data ?? const <String>{};
            final mechanics = (snapshot.data ?? const <MechanicModel>[]).where((item) => ids.contains(item.id)).toList();
            if (mechanics.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Henüz favori servisiniz yok.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))));
            return ListView(padding: const EdgeInsets.all(20), children: [for (final mechanic in mechanics) Padding(padding: const EdgeInsets.only(bottom: 12), child: MechanicCard(mechanic: mechanic, onTap: () => context.push('/screen/34', extra: mechanic))) ]);
          },
        ),
      ),
    );
  }
}
