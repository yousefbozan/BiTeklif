import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/valet/data/valet_model.dart';
import 'package:king_auto/features/valet/data/valet_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('SupabaseConfig.useSupabaseValet varsayılan olarak kapalıdır', () {
    expect(SupabaseConfig.useSupabaseValet, isFalse);
  });

  test('ValetReservation.toSupabaseInspectionInsertMap auth userId kullanır',
      () {
    final reservation = ValetReservation(
      id: 'valet-1',
      userUid: 'spoofed-uid',
      vehicleId: 'veh-uuid',
      pickupAddress: ' Maslak Mah. ',
      serviceAddress: ' TÜVTÜRK Maslak ',
      scheduledAt: DateTime.utc(2026, 12, 29, 10, 0),
      fee: -25,
      status: ValetStatus.pickedUp,
      assigneeId: 'spoofed-driver',
    );

    final map = reservation.toSupabaseInspectionInsertMap(
      userId: '11111111-1111-1111-1111-111111111111',
      validatedVehicleId: 'veh-uuid',
    );

    expect(map['user_id'], '11111111-1111-1111-1111-111111111111');
    expect(map['vehicle_id'], 'veh-uuid');
    expect(map['pickup_address'], 'Maslak Mah.');
    expect(map['inspection_center'], 'TÜVTÜRK Maslak');
    expect(map['valet_fee'], 0);
    expect(map['status'], 'created');
    expect(map.containsKey('driver_id'), isFalse);
  });

  test('ValetReservation.fromSupabaseMap durum ve alanları doğru eşler', () {
    final item = ValetReservation.fromSupabaseMap({
      'id': 'valet-uuid',
      'user_id': 'user-uuid',
      'vehicle_id': 'veh-uuid',
      'pickup_address': 'Levent',
      'inspection_center': 'Maslak İstasyon',
      'valet_fee': 750,
      'status': 'picked_up',
      'created_at': '2026-12-28T09:00:00Z',
    });

    expect(item.id, 'valet-uuid');
    expect(item.userUid, 'user-uuid');
    expect(item.pickupAddress, 'Levent');
    expect(item.serviceAddress, 'Maslak İstasyon');
    expect(item.fee, 750);
    expect(item.status, ValetStatus.pickedUp);
    expect(
      ValetReservation.statusFromSupabase('delivered'),
      ValetStatus.returned,
    );
  });

  test('TransportReservation.toSupabaseTowingInsertMap auth userId kullanır',
      () {
    final transport = TransportReservation(
      id: 'tr-1',
      userUid: 'spoofed-uid',
      valetReservationId: 'valet-uuid',
      destinationAddress: ' İstinye Garage ',
      scheduledAt: DateTime.utc(2026, 12, 29, 14, 0),
      estimatedFee: 1200,
      status: 'requested',
    );

    final map = transport.toSupabaseTowingInsertMap(
      userId: '11111111-1111-1111-1111-111111111111',
    );

    expect(map['user_id'], '11111111-1111-1111-1111-111111111111');
    expect(map['target_address'], 'İstinye Garage');
    expect(map['reason'], 'valet_transport');
    expect(map['status'], 'created');
  });

  test('Supabase yapılandırılmadığında ve oturum yokken vale işlemleri reddedilir',
      () async {
    final unconfigured = ValetRepository(useSupabase: true);
    expect(unconfigured.isConfigured, isFalse);
    expect(await unconfigured.watchReservations().first, isEmpty);

    final client = SupabaseClient(
      'https://example.supabase.co',
      'public-anon-key-placeholder',
    );
    addTearDown(client.dispose);

    final noSession = ValetRepository(
      useSupabase: true,
      supabaseClient: client,
    );
    expect(noSession.isConfigured, isTrue);
    expect(noSession.uid, isNull);
    expect(await noSession.watchReservations().first, isEmpty);

    final reservation = ValetReservation(
      id: 'valet-1',
      userUid: 'spoofed',
      vehicleId: 'veh-1',
      pickupAddress: 'Levent',
      serviceAddress: 'Maslak',
      scheduledAt: DateTime.utc(2026, 12, 29, 10, 0),
      fee: 500,
      status: ValetStatus.awaitingAssignment,
    );
    final transport = TransportReservation(
      id: 'tr-1',
      userUid: 'spoofed',
      valetReservationId: 'valet-1',
      destinationAddress: 'Maslak',
      scheduledAt: DateTime.utc(2026, 12, 29, 12, 0),
      estimatedFee: 900,
      status: 'requested',
    );

    await expectLater(
      noSession.createReservation(reservation),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Aktif Supabase oturumu bulunamadı'),
        ),
      ),
    );
    await expectLater(
      noSession.confirmPickup('valet-1', mileage: 1000, keyHandedOver: true),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      noSession.confirmReturn('valet-1', mileage: 1010),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      noSession.createTransportRequest(transport),
      throwsA(isA<StateError>()),
    );
  });
}
