// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import 'package:king_auto/features/valet/presentation/demo_valet_flow.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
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
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();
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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _entrance(
                      0,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Merhaba, Ahmet',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 20,
                                      height: 1.1,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Maslak, Istanbul',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      SizedBox(width: 3),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 17,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Bildirimler',
                              onPressed: () => context.push('/screen/39'),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.navy,
                                minimumSize: const Size(44, 44),
                              ),
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                size: 22,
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
                          onTap: () => context.push('/screen/40'),
                          onAddTap: () => context.push('/screen/06'),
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
                            suffixIcon: Icon(
                              Icons.tune_rounded,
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
                            icon: Icons.local_car_wash_outlined,
                            label: 'Oto Yıkama',
                            onTap: () => context.push('/screen/07?mode=wash'),
                          ),
                          _ServiceTile(
                            icon: Icons.local_shipping_outlined,
                            label: 'Çekici',
                            onTap: () => context.push('/screen/07?mode=towing'),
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
                      4,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: _KingAiShortcut(onTap: () => context.push('/king-ai')),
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
                                'Size yakın güvenilir ustalar',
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
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                        child: Column(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => context.push('/screen/07'),
                              icon: const Icon(Icons.search_rounded),
                              label: const Text('Gerçek servisleri keşfet'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _ValetCard(
                              onTap: () => openDemoValet(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _BottomNavigation(
              selectedIndex: _selectedTab,
              onSelected: _onBottomNavigation,
            ),
          ],
        ),
      ),
    );
  }

  void _onBottomNavigation(int index) {
    setState(() => _selectedTab = index);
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

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.onTap, required this.onAddTap});

  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final repository = VehicleRepository();
    if (!repository.isConfigured || repository.currentUid == null) {
      return _VehicleCardContent(
        onTap: onTap,
        onAddTap: onAddTap,
      );
    }
    return FutureBuilder<List<VehicleModel>>(
      future: repository.fetchVehicles(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _VehicleCardContent(
            onTap: onTap,
            onAddTap: onAddTap,
            loadFailed: true,
          );
        }
        VehicleModel? defaultVehicle;
        final vehicles = snapshot.data ?? const <VehicleModel>[];
        for (final vehicle in vehicles) {
          if (vehicle.isDefault) {
            defaultVehicle = vehicle;
            break;
          }
        }
        defaultVehicle ??= vehicles.isEmpty ? null : vehicles.first;
        return _VehicleCardContent(
          onTap: onTap,
          onAddTap: onAddTap,
          vehicle: defaultVehicle,
        );
      },
    );
  }
}

class _VehicleCardContent extends StatelessWidget {
  const _VehicleCardContent({
    required this.onTap,
    required this.onAddTap,
    this.vehicle,
    this.loadFailed = false,
  });

  final VoidCallback onTap;
  final VoidCallback onAddTap;
  final VehicleModel? vehicle;
  final bool loadFailed;

  @override
  Widget build(BuildContext context) {
    final selected = vehicle;
    final nextMaintenanceDate = selected?.nextMaintenanceDate;
    final nextMaintenanceMileage = selected?.nextMaintenanceMileage;
    final maintenanceDetails = <String>[
      if (nextMaintenanceDate != null)
        '${nextMaintenanceDate.day}.${nextMaintenanceDate.month}.${nextMaintenanceDate.year}',
      if (nextMaintenanceMileage != null) '$nextMaintenanceMileage km',
    ];
    final vehicleTitle = _vehicleTitle(selected);
    final vehicleSubtitle = _vehicleSubtitle(selected);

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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    selected == null ? '0 / 2' : '1 / 2',
                    style: TextStyle(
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
                        vehicleTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        vehicleSubtitle,
                        style: TextStyle(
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

  String _vehicleTitle(VehicleModel? selected) {
    if (loadFailed) return 'Araç bilgisi yüklenemedi';
    if (selected == null) return 'Henüz araç eklenmedi';
    final title = [selected.brand, selected.model]
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    return title.isEmpty ? 'Araç bilgisi eksik' : title;
  }

  String _vehicleSubtitle(VehicleModel? selected) {
    if (loadFailed) return 'Garaj bilgisi şu an okunamadı';
    if (selected == null) return 'Araç ekleyerek garajınızı oluşturun';
    final plate = selected.plate.trim();
    final plateLabel = plate.isEmpty ? 'Plaka yok' : plate;
    return '$plateLabel  •  ${selected.mileage} km';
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

class _KingAiShortcut extends StatelessWidget {
  const _KingAiShortcut({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: const Color(0xFFEAF1FF), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.auto_awesome_rounded, color: AppColors.blue),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('King AI', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('Aracınız için kişisel asistan', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ])),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.blue, size: 19),
            ]),
          ),
        ),
      );
}

class MechanicCardPreview extends StatelessWidget {
  const MechanicCardPreview({super.key, 
    required this.name,
    required this.service,
    required this.rating,
    required this.distance,
    required this.onTap,
  });

  final String name;
  final String service;
  final String rating;
  final String distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.home_repair_service_rounded,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$rating  •  $distance',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      service,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ValetCard extends StatelessWidget {
  const _ValetCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => DemoHomeMobilityCards(onValetTap: onTap);
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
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
