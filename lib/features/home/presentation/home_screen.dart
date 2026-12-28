import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_fab.dart';
import 'package:king_auto/features/mechanics/data/mechanic_model.dart';
import 'package:king_auto/features/mechanics/data/mechanic_repository.dart';
import 'package:king_auto/features/mechanics/presentation/mechanic_card.dart';
import 'package:king_auto/features/notifications/data/notification_repository.dart';
import 'package:king_auto/features/profile/data/profile_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  /// Each part loads on its own, so one failure does not hide the others.
  Future<String?>? _firstName;
  Future<List<VehicleModel>>? _vehicles;
  Future<List<MechanicModel>>? _mechanics;
  Stream<int>? _unread;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();
    _load();
  }

  void _load() {
    final user = SupabaseConfig.client?.auth.currentUser;
    if (user == null) return;
    _firstName = ProfileRepository()
        .fetchProfile()
        .then((profile) => profile.firstName?.trim());
    _vehicles = VehicleRepository().fetchVehicles();
    _mechanics = MechanicRepository().fetchMechanics().then((items) =>
        MechanicRepository().filterAndSort(items)
            .take(3)
            .toList());
    _unread ??= NotificationRepository()
        .watch()
        .map((items) => items.where((item) => item.isUnread).length);
  }

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) setState(_load);
  }

  Future<void> _refresh() async {
    setState(_load);
    // Each section shows its own failure.
    await Future.wait([
      for (final future in [_firstName, _vehicles, _mechanics])
        if (future != null) future.then((_) {}, onError: (_) {}),
    ]);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Widget _entrance(int index, Widget child) {
    final start = (index * 0.08).clamp(0.0, 0.48);
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      floatingActionButton: const KingAiFab(),
      bottomNavigationBar: _BottomNavigation(onSelected: _onBottomNavigation),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _entrance(
                      0,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: FutureBuilder<String?>(
                                future: _firstName,
                                builder: (context, snapshot) {
                                  final name = snapshot.data ?? '';
                                  return Text(
                                    name.isEmpty ? 'Merhaba' : 'Merhaba, $name',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 20,
                                      height: 1.1,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: 'Bildirimler',
                              onPressed: () => _open('/screen/39'),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.navy,
                                minimumSize: const Size(44, 44),
                              ),
                              icon: StreamBuilder<int>(
                                stream: _unread,
                                builder: (context, snapshot) {
                                  final unread = snapshot.data ?? 0;
                                  return Badge(
                                    isLabelVisible: unread > 0,
                                    label: Text(unread > 99 ? '99+' : '$unread'),
                                    child: const Icon(
                                      Icons.notifications_none_rounded,
                                      size: 22,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _entrance(
                      1,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: _VehicleCard(
                          vehicles: _vehicles,
                          onTap: () => _open('/screen/40'),
                          onAddTap: () => _open('/screen/06'),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _entrance(
                      2,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: TextField(
                          readOnly: true,
                          onTap: () => context.push('/screen/41'),
                          decoration: const InputDecoration(
                            hintText: 'Hangi hizmete ihtiyacınız var?',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _entrance(
                      3,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Aracınız için hizmetler',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push('/screen/41'),
                              child: const Text(
                                'Tümü',
                                style: TextStyle(
                                  color: AppColors.blue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    sliver: SliverGrid(
                      delegate: SliverChildListDelegate(
                        [
                          _ServiceTile(
                            icon: Icons.build_circle_outlined,
                            label: 'Oto Tamir',
                            onTap: () => context.push('/screen/07'),
                          ),
                          _ServiceTile(
                            icon: Icons.car_crash_outlined,
                            label: 'Kaporta & Boya',
                            onTap: () => context.push('/screen/07?mode=bodywork'),
                          ),
                          _ServiceTile(
                            icon: Icons.tire_repair_outlined,
                            label: 'Lastik',
                            onTap: () => context.push('/screen/07?mode=tires'),
                          ),
                          _ServiceTile(
                            icon: Icons.electric_bolt_rounded,
                            label: 'Oto Elektrik',
                            onTap: () => context.push('/screen/07?mode=electrical'),
                          ),
                          _ServiceTile(
                            icon: Icons.local_taxi_outlined,
                            label: 'Vale',
                            onTap: () => context.push('/screen/11'),
                          ),
                          _ServiceTile(
                            icon: Icons.local_car_wash_outlined,
                            label: 'Oto Yıkama',
                            onTap: () => context.push('/screen/15'),
                          ),
                          _ServiceTile(
                            icon: Icons.local_shipping_outlined,
                            label: 'Çekici',
                            onTap: () => context.push('/screen/14'),
                          ),
                          _ServiceTile(
                            icon: Icons.fact_check_outlined,
                            label: 'Ekspertiz',
                            onTap: () => context.push('/screen/07?mode=inspection'),
                          ),
                          _ServiceTile(
                            icon: Icons.event_available_outlined,
                            label: 'Periyodik Bakım',
                            onTap: () => context.push('/screen/07?mode=maintenance'),
                          ),
                        ],
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 82,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _entrance(
                      5,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Öne çıkan ustalar',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push('/screen/07'),
                              child: const Text(
                                'Tümünü gör',
                                style: TextStyle(
                                  color: AppColors.blue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _entrance(
                      6,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            20, 10, 20, KingAiFab.listBottomPadding),
                        child: _TopMechanics(
                          mechanics: _mechanics,
                          onTap: (mechanic) =>
                              _open('/screen/34?id=${mechanic.id}'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  void _onBottomNavigation(int index) {
    switch (index) {
      case 0:
        break;
      case 1:
        context.go('/screen/07');
        break;
      case 2:
        context.go('/screen/21');
        break;
      case 3:
        context.go('/screen/26');
        break;
      case 4:
        context.go('/screen/32');
        break;
    }
  }
}

class _TopMechanics extends StatelessWidget {
  const _TopMechanics({required this.mechanics, required this.onTap});

  /// Null while signed out.
  final Future<List<MechanicModel>>? mechanics;
  final ValueChanged<MechanicModel> onTap;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.textSecondary, fontSize: 13);
    if (mechanics == null) {
      return const Text('Ustaları görmek için giriş yapın.', style: style);
    }
    return FutureBuilder<List<MechanicModel>>(
      future: mechanics,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(friendlyError(snapshot.error!), style: style);
        }
        final items = snapshot.data;
        if (items == null) return const LinearProgressIndicator();
        if (items.isEmpty) {
          return const Text('Henüz listelenen usta yok.', style: style);
        }
        return Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MechanicCard(mechanic: item, onTap: () => onTap(item)),
              ),
          ],
        );
      },
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard(
      {required this.vehicles, required this.onTap, required this.onAddTap});

  /// Null while signed out.
  final Future<List<VehicleModel>>? vehicles;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    if (vehicles == null) {
      return _VehicleCardContent(
        onTap: onTap,
        onAddTap: onAddTap,
        title: 'Garajınız',
        subtitle: 'Araçlarınızı görmek için giriş yapın',
      );
    }
    return FutureBuilder<List<VehicleModel>>(
      future: vehicles,
      builder: (context, snapshot) {
        final items = snapshot.data;
        if (items == null) {
          return _VehicleCardContent(
            onTap: onTap,
            onAddTap: onAddTap,
            title: snapshot.hasError
                ? 'Araç bilgisi yüklenemedi'
                : 'Araçlar yükleniyor…',
            subtitle:
                snapshot.hasError ? friendlyError(snapshot.error!) : '',
          );
        }
        if (items.isEmpty) {
          return _VehicleCardContent(
            onTap: onTap,
            onAddTap: onAddTap,
            title: 'Henüz araç eklenmedi',
            subtitle: 'Araç ekleyerek garajınızı oluşturun',
          );
        }
        // The list is ordered with the default vehicle first.
        final vehicle = items.first;
        return _VehicleCardContent(
          onTap: onTap,
          onAddTap: onAddTap,
          title: vehicle.title,
          subtitle: '${vehicle.plateLabel}  •  ${vehicle.mileage} km',
          vehicle: vehicle,
          count: items.length,
        );
      },
    );
  }
}

class _VehicleCardContent extends StatelessWidget {
  const _VehicleCardContent({
    required this.onTap,
    required this.onAddTap,
    required this.title,
    required this.subtitle,
    this.vehicle,
    this.count,
  });

  final VoidCallback onTap;
  final VoidCallback onAddTap;
  final String title;
  final String subtitle;
  final VehicleModel? vehicle;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final selected = vehicle;
    final nextMaintenanceDate = selected?.nextMaintenanceDate;
    final nextMaintenanceMileage = selected?.nextMaintenanceMileage;
    final maintenanceDetails = <String>[
      if (nextMaintenanceDate != null)
        formatDate(nextMaintenanceDate),
      if (nextMaintenanceMileage != null) '$nextMaintenanceMileage km',
    ];

    return Container(
      height: 224,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF101B2D), Color(0xFF1B3150)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A101B2D),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'GARAJIM',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                if (count != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count araç',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      if (maintenanceDetails.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          'Sonraki bakım: ${maintenanceDetails.join(' • ')}',
                          style: const TextStyle(color: Color(0xFF94E7F2), fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Araç ekle',
                  onPressed: onAddTap,
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                  ),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 9, 4, 7),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.blue, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.onSelected});

  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: 0,
      height: 72,
      elevation: 0,
      backgroundColor: AppColors.white,
      indicatorColor: const Color(0xFFEAF1FF),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Ana Sayfa',
        ),
        NavigationDestination(
          icon: Icon(Icons.handyman_outlined),
          selectedIcon: Icon(Icons.handyman_rounded),
          label: 'Hizmetler',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'İşlemler',
        ),
        NavigationDestination(
          icon: Icon(Icons.directions_car_outlined),
          selectedIcon: Icon(Icons.directions_car_filled),
          label: 'Garajım',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profil',
        ),
      ],
      onDestinationSelected: onSelected,
    );
  }
}
