import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/requests/data/service_request_model.dart';
import 'package:king_auto/features/requests/data/service_request_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('SupabaseConfig.useSupabaseServiceRequests varsayılan olarak kapalıdır',
      () {
    expect(SupabaseConfig.useSupabaseServiceRequests, isFalse);
  });

  test(
      'ServiceRequestModel.toSupabaseDraftMap customer_id olarak auth customerId kullanır',
      () {
    const model = ServiceRequestModel(
      id: 'req-1',
      userUid: 'spoofed-user',
      vehicleId: ' veh-uuid ',
      serviceCategory: 'Periyodik bakım',
      description: ' 10.000 km bakımı ',
      deliveryPreference: DeliveryPreference.valet,
      status: ServiceRequestStatus.submitted,
    );

    final map = model.toSupabaseDraftMap(
      customerId: '11111111-1111-1111-1111-111111111111',
      categoryId: '22222222-2222-2222-2222-222222222222',
    );

    expect(map['customer_id'], '11111111-1111-1111-1111-111111111111');
    expect(map['vehicle_id'], 'veh-uuid');
    expect(map['category_id'], '22222222-2222-2222-2222-222222222222');
    expect(map['description'], '10.000 km bakımı');
    expect(map['delivery_preference'], 'valet');
    expect(map['status'], 'draft');
  });

  test('ServiceRequestModel.fromSupabaseMap durum ve alanları doğru eşler', () {
    final req = ServiceRequestModel.fromSupabaseMap({
      'id': 'req-uuid',
      'customer_id': 'cust-uuid',
      'vehicle_id': 'veh-uuid',
      'category_id': 'cat-uuid',
      'description': 'Fren kontrolü',
      'delivery_preference': 'self_drop_off',
      'status': 'quotes_received',
      'created_at': '2026-12-20T12:00:00Z',
    });

    expect(req.id, 'req-uuid');
    expect(req.userUid, 'cust-uuid');
    expect(req.vehicleId, 'veh-uuid');
    expect(req.deliveryPreference, DeliveryPreference.selfDropOff);
    expect(req.status, ServiceRequestStatus.offersReceived);
    expect(
      ServiceRequestModel.statusFromSupabase('completed'),
      ServiceRequestStatus.closed,
    );
  });

  test('ServiceOfferModel.fromSupabaseMap service_quotes satırını okur', () {
    final offer = ServiceOfferModel.fromSupabaseMap({
      'id': 'quote-uuid',
      'request_id': 'req-uuid',
      'mechanic_id': 'mech-uuid',
      'business_name': 'Maslak Oto',
      'amount': 2450.5,
      'duration_minutes': 90,
      'description': 'Ön balata değişimi',
      'valid_until': '2026-12-30T18:00:00Z',
      'status': 'offered',
    });

    expect(offer.id, 'quote-uuid');
    expect(offer.requestId, 'req-uuid');
    expect(offer.mechanicId, 'mech-uuid');
    expect(offer.mechanicName, 'Maslak Oto');
    expect(offer.price, 2450.5);
    expect(offer.durationMinutes, 90);
    expect(offer.status, 'offered');
    expect(offer.validUntil?.toUtc().day, 30);
  });

  test('Supabase yapılandırılmadığında ve oturum yokken talepler/teklifler reddedilir',
      () async {
    final unconfigured = ServiceRequestRepository(useSupabase: true);
    expect(unconfigured.isConfigured, isFalse);
    expect(await unconfigured.watchRequests().first, isEmpty);
    expect(await unconfigured.watchOffers('req-1').first, isEmpty);

    final client = SupabaseClient(
      'https://example.supabase.co',
      'public-anon-key-placeholder',
    );
    addTearDown(client.dispose);

    final noSession = ServiceRequestRepository(
      useSupabase: true,
      supabaseClient: client,
    );
    expect(noSession.isConfigured, isTrue);
    expect(noSession.uid, isNull);
    expect(await noSession.watchRequests().first, isEmpty);
    expect(await noSession.watchOffers('req-1').first, isEmpty);

    const req = ServiceRequestModel(
      id: 'req-1',
      userUid: 'spoofed',
      vehicleId: 'veh-1',
      serviceCategory: 'Bakım',
      description: 'Test',
      deliveryPreference: DeliveryPreference.selfDropOff,
      status: ServiceRequestStatus.submitted,
    );
    const offer = ServiceOfferModel(
      id: 'quote-1',
      requestId: 'req-1',
      mechanicId: 'mech-1',
      mechanicName: 'Usta',
      price: 1000,
      durationMinutes: 60,
      description: 'Test',
      status: 'offered',
    );

    await expectLater(
      noSession.createRequest(req),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Aktif Supabase oturumu bulunamadı'),
        ),
      ),
    );
    await expectLater(
      noSession.acceptOffer(req, offer),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      noSession.rejectOffer(offer),
      throwsA(isA<StateError>()),
    );
  });
}
