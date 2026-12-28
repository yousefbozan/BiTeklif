import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/vehicle/data/maintenance_record.dart';
import 'package:king_auto/features/vehicle/data/maintenance_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

void main() {
  test('SupabaseConfig.useSupabaseVehicles varsayılan olarak kapalıdır', () {
    expect(SupabaseConfig.useSupabaseVehicles, isFalse);
  });

  test('VehicleModel.toSupabaseMap istemci ownerUid yerine auth ownerId kullanır', () {
    const model = VehicleModel(
      id: 'veh-1',
      ownerUid: 'spoofed-client-uid',
      brand: ' Volkswagen ',
      model: ' Golf ',
      modelYear: '2021',
      plate: ' 34 ABC 123 ',
      fuelType: 'Benzin',
      transmission: 'Otomatik',
      mileage: -50,
      engineSize: '1.5 TSI',
      isDefault: true,
    );

    final map = model.toSupabaseMap(ownerId: '11111111-1111-1111-1111-111111111111');

    expect(map['owner_id'], '11111111-1111-1111-1111-111111111111');
    expect(map['brand'], 'Volkswagen');
    expect(map['model'], 'Golf');
    expect(map['model_year'], 2021);
    expect(map['plate'], '34 ABC 123');
    expect(map['engine'], '1.5 TSI');
    expect(map['mileage'], 0);
    expect(map['is_default'], isTrue);
    expect(map.containsKey('imageUrl'), isFalse);
  });

  test('VehicleModel.toSupabaseMap geçersiz model yılını null yapar', () {
    const model = VehicleModel(
      id: 'veh-2',
      ownerUid: '',
      brand: 'BMW',
      model: '320i',
      modelYear: 'belirsiz',
      plate: '',
      fuelType: '',
      transmission: '',
      mileage: 12000,
      isDefault: false,
    );

    final map = model.toSupabaseMap(ownerId: 'auth-uid');
    expect(map['model_year'], isNull);
    expect(map['plate'], isNull);
    expect(map['fuel_type'], isNull);
    expect(map['transmission'], isNull);
  });

  test('VehicleModel.fromSupabaseMap snake_case alanları doğru okur', () {
    final vehicle = VehicleModel.fromSupabaseMap({
      'id': '22222222-2222-2222-2222-222222222222',
      'owner_id': '11111111-1111-1111-1111-111111111111',
      'brand': 'Toyota',
      'model': 'Corolla',
      'model_year': 2020,
      'plate': '06 XYZ 99',
      'fuel_type': 'Hibrit',
      'transmission': 'Otomatik',
      'engine': '1.8',
      'mileage': 45000,
      'is_default': true,
      'last_maintenance_at': '2026-10-01T10:00:00Z',
      'last_maintenance_mileage': 42000,
    });

    expect(vehicle.id, '22222222-2222-2222-2222-222222222222');
    expect(vehicle.ownerUid, '11111111-1111-1111-1111-111111111111');
    expect(vehicle.modelYear, '2020');
    expect(vehicle.engineSize, '1.8');
    expect(vehicle.isDefault, isTrue);
    expect(vehicle.lastMaintenanceMileage, 42000);
    expect(vehicle.lastMaintenanceDate?.toUtc().year, 2026);
  });

  test('MaintenanceRecord Supabase dönüşümleri alanları ve sınırları korur', () {
    final servicedAt = DateTime.utc(2026, 11, 15, 9, 30);
    final insertMap = MaintenanceRecord.toSupabaseInsertMap(
      vehicleId: 'veh-uuid',
      category: ' Periyodik bakım ',
      date: servicedAt,
      mileage: -10,
      description: ' Yağ ve filtre değişimi ',
      serviceName: ' Maslak Oto ',
      cost: -100,
    );

    expect(insertMap['vehicle_id'], 'veh-uuid');
    expect(insertMap['category'], 'Periyodik bakım');
    expect(insertMap['serviced_at'], '2026-11-15T09:30:00.000Z');
    expect(insertMap['mileage'], 0);
    expect(insertMap['cost'], 0);
    expect(insertMap['currency'], 'TRY');
    expect(insertMap['service_provider_name'], 'Maslak Oto');

    final record = MaintenanceRecord.fromSupabaseMap({
      'id': 'rec-1',
      'category': 'Fren',
      'serviced_at': '2026-11-15T09:30:00Z',
      'mileage': 50000,
      'description': 'Balata değişimi',
      'service_provider_name': 'Maslak Oto',
      'cost': 3200.5,
    });

    expect(record.id, 'rec-1');
    expect(record.category, 'Fren');
    expect(record.serviceName, 'Maslak Oto');
    expect(record.cost, 3200.5);
    expect(record.documentUrl, isNull);
  });

  test('Supabase modu yapılandırılmadığında repository güvenli hata verir', () async {
    final vehicleRepo = VehicleRepository(useSupabase: true);
    final maintenanceRepo = MaintenanceRepository(useSupabase: true);

    expect(vehicleRepo.isConfigured, isFalse);
    expect(vehicleRepo.currentUid, isNull);
    await expectLater(vehicleRepo.fetchVehicles(), throwsA(isA<StateError>()));
    await expectLater(
      maintenanceRepo.addRecord(
        vehicleId: 'veh-1',
        category: 'Bakım',
        date: DateTime.utc(2026, 12, 1),
        mileage: 1000,
        description: 'Kontrol',
        serviceName: 'Servis',
        cost: 500,
      ),
      throwsA(isA<StateError>()),
    );
  });
}
