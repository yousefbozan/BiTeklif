import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_fab.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  final _repository = VehicleRepository();

  Future<void> _open(String route, Future<void> Function() reload,
      {Object? extra}) async {
    await context.push(route, extra: extra);
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text(
          'Garajım',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      floatingActionButton: const KingAiFab(),
      body: SessionGate(
        description: 'Garajınızı görmek için giriş yapın.',
        builder: (_) => AsyncLoader<List<VehicleModel>>(
        load: _repository.fetchVehicles,
        builder: (context, vehicles, reload) {
          if (vehicles.isEmpty) {
            return AppStateView(
              icon: Icons.directions_car_outlined,
              title: 'Henüz aracınız yok',
              description:
                  'Aracınızı ekleyin; bakım ve servis bilgileriniz tek yerde takip edilsin.',
              actionLabel: 'Araç ekle',
              onAction: () => _open('/screen/06', reload),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              KingAiFab.listBottomPadding,
            ),
            children: [
              for (final vehicle in vehicles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _VehicleCard(
                    vehicle: vehicle,
                    onTap: () => _open('/screen/27', reload, extra: vehicle),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _open('/screen/06', reload),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.blue,
                  side: const BorderSide(color: AppColors.blue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Yeni araç ekle',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
      )),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle, required this.onTap});

  final VehicleModel vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: vehicle.isDefault
                  ? AppColors.blue.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: const Color(0xFF101B2D),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.directions_car_filled_rounded,
                  color: AppColors.cyan,
                  size: 42,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${vehicle.plateLabel}  •  ${vehicle.mileage} km',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        if (vehicle.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF1FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Varsayılan',
                              style: TextStyle(
                                color: AppColors.blue,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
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
