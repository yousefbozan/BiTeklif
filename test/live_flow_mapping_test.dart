import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/car_wash/data/car_wash_repository.dart';
import 'package:king_auto/features/notifications/data/notification_repository.dart';
import 'package:king_auto/features/quotes/data/business_quote_repository.dart';
import 'package:king_auto/features/roles/data/role_workspace_repository.dart';
import 'package:king_auto/features/service_tracking/data/service_job_model.dart';
import 'package:king_auto/features/towing/data/towing_repository.dart';
import 'package:king_auto/features/valet/data/valet_model.dart';

void main() {
  AppNotification notification(String type, Map<String, dynamic> payload) =>
      AppNotification.fromMap({
        'id': 'n1',
        'notification_type': type,
        'title': 'Başlık',
        'body': 'Metin',
        'payload': payload,
      });

  test('Bildirim ilgili gerçek ekrana gider', () {
    expect(notification('quote', {'request_id': 'r1'}).route,
        '/screen/29?id=r1');
    expect(notification('service', {'service_job_id': 'j1'}).route,
        '/service-tracking/j1');
    expect(notification('message', {'conversation_id': 'c1'}).route,
        '/screen/38?id=c1');
    expect(
        notification('request', {'request_id': 'r', 'business_id': 'b'}).route,
        '/workspace/requests?business=b');
    expect(notification('service', {}).route, isNull);
    expect(notification('quote', {}).isUnread, isTrue);
  });

  test('Vale adımları sunucu geçişleriyle aynıdır', () {
    expect(nextValetStatuses('created'), isEmpty);
    expect(nextValetStatuses('picked_up'), ['inspection_started', 'returning']);
    expect(nextValetStatuses('inspection_started'), ['passed', 'failed']);
    expect(nextValetStatuses('passed'), ['returning']);
    expect(nextValetStatuses('returning'), isEmpty,
        reason: 'İade, kilometre formuyla onaylanır.');
  });

  test('Vale teslim kaydı talebe bağlanır', () {
    final item = VehicleHandover.fromMap({
      'id': 'h1',
      'handover_type': 'pickup',
      'mileage': 1200,
      'customer_confirmed': false,
      'valet_assignments': {'inspection_request_id': 'v1'},
    });
    expect(item.isPickup, isTrue);
    expect(item.requestId, 'v1');
    expect(item.mileage, 1200);
  });

  test('Çekici adımları sırayla ilerler', () {
    expect(nextTowingStatus('offer_accepted'), 'on_the_way');
    expect(nextTowingStatus('arrived'), 'completed');
    expect(nextTowingStatus('completed'), isNull);
    final task = TowingTask.fromMap({
      'id': 't1',
      'status': 'offer_received',
      'is_mine': false,
      'offer_status': 'pending',
      'offer_price': 900,
    });
    expect(task.canOffer, isFalse);
  });

  test('Yıkama randevu saati tstzrange alanından okunur', () {
    expect(
        CarWashReservation.rangeStart(
            '["2026-12-29 10:00:00+00","2026-12-29 11:00:00+00")'),
        DateTime.utc(2026, 12, 29, 10));
    expect(CarWashReservation.rangeStart(null), isNull);
  });

  test('Çalışma saati doğrulanır ve sunucu biçimine çevrilir', () {
    expect(BusinessListing.validateHours(''), isNull);
    expect(BusinessListing.validateHours('09:00-18:00'), isNull);
    expect(BusinessListing.validateHours('18:00-09:00'), isNotNull);
    expect(BusinessListing.validateHours('9-18'), isNotNull);
    expect(
        const BusinessListing(workingHours: {'mon': '09:00 - 18:00', 'sun': ''})
            .hoursToJson(),
        {
          'mon': {'open': '09:00', 'close': '18:00'}
        });
  });

  test('İşletme yalnızca açık talebe bir kez teklif verebilir', () {
    BusinessServiceRequest request(String status, [String? quote]) =>
        BusinessServiceRequest.fromMap(
            {'id': 'r', 'status': status, 'quote_status': quote});
    expect(request('submitted').canQuote, isTrue);
    expect(request('quotes_received', 'offered').canQuote, isFalse);
    expect(request('submitted', 'rejected').canQuote, isTrue);
    expect(request('accepted').canQuote, isFalse);
  });

  test('Servis adımlarında müşteriye teslim yalnızca müşteri onayıyladır', () {
    expect(nextServiceJobStatuses('service_approved'), ['arrived_at_service']);
    expect(nextServiceJobStatuses('ready_for_delivery'), isEmpty);
  });
}
