import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class VehicleSelectionScreen extends StatefulWidget {
  const VehicleSelectionScreen({super.key});

  @override
  State<VehicleSelectionScreen> createState() => _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState extends State<VehicleSelectionScreen> {
  final _repository = VehicleRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text(
          'Araç seçin',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SessionGate(
        description: 'Araçlarınızı görmek için giriş yapın.',
        builder: (_) => AsyncLoader<List<VehicleModel>>(
        load: _repository.fetchVehicles,
        builder: (context, vehicles, reload) {
          if (vehicles.isEmpty) {
            return AppStateView(
              icon: Icons.directions_car_outlined,
              title: 'Kayıtlı aracınız yok',
              description: 'Araç seçebilmek için önce garajınıza araç ekleyin.',
              actionLabel: 'Araç ekle',
              onAction: () async {
                await context.push('/screen/06');
                await reload();
              },
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: vehicles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              return ListTile(
                tileColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color:
                        vehicle.isDefault ? AppColors.blue : AppColors.border,
                  ),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF1FF),
                  child: Icon(
                    Icons.directions_car_filled_rounded,
                    color: AppColors.blue,
                  ),
                ),
                title: Text(
                  vehicle.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  '${vehicle.plateLabel}  •  ${vehicle.mileage} km',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                trailing: vehicle.isDefault
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                      )
                    : const Icon(
                        Icons.radio_button_unchecked,
                        color: AppColors.textSecondary,
                      ),
                onTap: () async {
                  try {
                    await _repository.setDefaultVehicle(vehicle.id);
                    if (!context.mounted) return;
                    goBack(context);
                  } catch (error) {
                    if (context.mounted) {
                      showMessage(context, friendlyError(error));
                    }
                  }
                },
              );
            },
          );
        },
      )),
    );
  }
}
