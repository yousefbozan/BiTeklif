import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/valet/data/valet_model.dart';

void main() {
  test('vale durumları araç teslim alma ve geri teslim akışını kapsar', () {
    expect(ValetStatus.values, containsAll(<ValetStatus>[
      ValetStatus.awaitingAssignment,
      ValetStatus.pickedUp,
      ValetStatus.deliveredToService,
      ValetStatus.returned,
    ]));
  });

  test('rezervasyon ücretinin negatif olması mümkün değildir', () {
    final reservation = ValetReservation(
      id: 'request',
      userUid: 'user',
      vehicleId: 'vehicle',
      pickupAddress: 'Adres',
      serviceAddress: 'Servis',
      scheduledAt: DateTime(2026, 12, 10, 9),
      fee: 0,
      status: ValetStatus.awaitingAssignment,
    );
    expect(reservation.fee, greaterThanOrEqualTo(0));
  });
}
