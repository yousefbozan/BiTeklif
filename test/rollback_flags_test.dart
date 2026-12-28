import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/mechanics/data/mechanic_repository.dart';
import 'package:king_auto/features/requests/data/service_request_repository.dart';
import 'package:king_auto/features/valet/data/valet_model.dart';
import 'package:king_auto/features/valet/data/valet_repository.dart';
import 'package:king_auto/features/vehicle/data/maintenance_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

void main() {
  final configurationError = throwsA(isA<StateError>()
      .having((e) => e.message, 'message', contains('Firebase')));

  test('USE_SUPABASE_*=false yolu durur ve örnek veriye düşmeden hata verir',
      () async {
    await expectLater(MechanicRepository(useSupabase: false).fetchMechanics(),
        configurationError);
    await expectLater(VehicleRepository(useSupabase: false).fetchVehicles(),
        configurationError);
    await expectLater(
        MaintenanceRepository(useSupabase: false).watchRecords('v').first,
        configurationError);
    expect(ServiceRequestRepository(useSupabase: false).isConfigured, isFalse);
    await expectLater(
        ValetRepository(useSupabase: false)
            .createTransportRequest(TransportReservation(
          id: '',
          userUid: '',
          valetReservationId: 'v',
          destinationAddress: 'Adres',
          scheduledAt: DateTime(2027),
          estimatedFee: 0,
          status: 'requested',
        )),
        configurationError);
  });
}
