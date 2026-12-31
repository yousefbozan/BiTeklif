import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';

class CarWashService {
  const CarWashService({
    required this.id,
    required this.name,
    required this.price,
    required this.durationMinutes,
    this.description,
  });

  final String id, name;
  final double price;
  final int durationMinutes;
  final String? description;
}

class CarWashBusiness {
  const CarWashBusiness(
      {required this.id,
      required this.name,
      this.address,
      this.services = const []});

  final String id, name;
  final String? address;
  final List<CarWashService> services;

  factory CarWashBusiness.fromMap(Map<String, dynamic> data) => CarWashBusiness(
        id: data['id'] as String,
        name: data['business_name'] as String? ?? '',
        address: data['address'] as String?,
        services: [
          for (final item in (data['car_wash_services'] as List? ?? const [])
              .cast<Map<String, dynamic>>())
            if (item['is_active'] != false)
              CarWashService(
                id: item['id'] as String,
                name: item['name'] as String? ?? '',
                price: (item['price'] as num?)?.toDouble() ?? 0,
                durationMinutes: (item['duration_minutes'] as num?)?.toInt() ?? 0,
                description: item['description'] as String?,
              )
        ],
      );
}

class CarWashReservation {
  const CarWashReservation({
    required this.id,
    required this.businessName,
    required this.serviceName,
    required this.status,
    required this.price,
    this.startsAt,
  });

  final String id, businessName, serviceName, status;
  final double price;
  final DateTime? startsAt;

  factory CarWashReservation.fromMap(Map<String, dynamic> data) {
    final business = data['car_wash_businesses'];
    final service = data['car_wash_services'];
    return CarWashReservation(
      id: data['id'] as String,
      businessName:
          business is Map ? business['business_name'] as String : 'Oto yıkama',
      serviceName: service is Map ? service['name'] as String : 'Yıkama',
      status: data['status'] as String? ?? 'pending',
      price: (data['total_price'] as num?)?.toDouble() ?? 0,
      startsAt: rangeStart(data['scheduled_slot'] as String?),
    );
  }

  /// Lower bound of a Postgres range such as
  /// `["2026-12-29 10:00:00+00","2026-12-29 11:00:00+00")`.
  static DateTime? rangeStart(String? range) {
    final match = RegExp(r'^[\[(]"?([^",]+)"?,').firstMatch(range ?? '');
    return match == null ? null : DateTime.tryParse(match.group(1)!);
  }
}

String carWashStatusLabel(String status) => switch (status) {
      'pending' => 'İşletme onayı bekleniyor',
      'confirmed' => 'Onaylandı',
      'rejected' => 'İşletme kabul edemedi',
      'started' => 'Yıkama başladı',
      'completed' => 'Tamamlandı',
      'cancelled' => 'İptal edildi',
      _ => 'Durum güncelleniyor',
    };

class CarWashRepository {
  CarWashRepository({SupabaseClient? client}) : _override = client;

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  Future<List<CarWashBusiness>> fetchBusinesses() async {
    final rows = await _client
        .from('car_wash_businesses')
        .select('id, business_name, address, car_wash_services(*)')
        .eq('is_active', true)
        .order('business_name', ascending: true);
    return rows
        .map(CarWashBusiness.fromMap)
        .where((item) => item.services.isNotEmpty)
        .toList();
  }

  Future<List<CarWashReservation>> fetchReservations() async {
    final rows = await _client
        .from('car_wash_reservations')
        .select(
            '*, car_wash_businesses(business_name), car_wash_services(name)')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(CarWashReservation.fromMap).toList();
  }

  /// Price and duration are read from the service row on the server.
  Future<void> reserve(
      {required String serviceId,
      required String vehicleId,
      required DateTime startsAt}) async {
    try {
      await _client.rpc('create_car_wash_reservation', params: {
        'p_service_id': serviceId,
        'p_vehicle_id': vehicleId,
        'p_starts_at': startsAt.toUtc().toIso8601String(),
      });
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
