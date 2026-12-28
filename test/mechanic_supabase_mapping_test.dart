import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/mechanics/data/mechanic_model.dart';
import 'package:king_auto/features/mechanics/data/mechanic_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('SupabaseConfig.useSupabaseMechanics varsayılan olarak açıktır', () {
    expect(SupabaseConfig.useSupabaseMechanics, isTrue);
  });

  test('MechanicModel.fromSupabaseMap mechanic_profiles alanlarını doğru okur', () {
    final mechanic = MechanicModel.fromSupabaseMap({
      'id': '33333333-3333-3333-3333-333333333333',
      'display_name': 'Maslak Oto Servis',
      'specializations': ['Mekanik', 'Periyodik bakım'],
      'is_active': true,
      'is_verified': true,
      'address': 'Maslak, İstanbul',
      'rating': 4.9,
      'review_count': 42,
      'starting_price': 1500,
      'distance_km': 2.4,
    });

    expect(mechanic.id, '33333333-3333-3333-3333-333333333333');
    expect(mechanic.name, 'Maslak Oto Servis');
    expect(mechanic.categories, ['Mekanik', 'Periyodik bakım']);
    expect(mechanic.services, ['Mekanik', 'Periyodik bakım']);
    expect(mechanic.isOpen, isNull,
        reason: 'Çalışma saati bilinmiyorsa açık/kapalı uydurulmaz.');
    expect(mechanic.verified, isTrue);
    expect(mechanic.address, 'Maslak, İstanbul');
    expect(mechanic.rating, 4.9);
    expect(mechanic.reviewCount, 42);
    expect(mechanic.startingPrice, 1500);
    expect(mechanic.distanceKm, 2.4);
  });

  test('Supabase modu yapılandırılmadığında demo moduna düşmez ve hata verir', () async {
    final repository = MechanicRepository(useSupabase: true);

    expect(repository.isConfigured, isFalse);
    expect(repository.uid, isNull);
    expect(await repository.favoriteIds().first, isEmpty);
    await expectLater(repository.fetchMechanics(), throwsA(isA<StateError>()));
    await expectLater(
      repository.setFavorite('33333333-3333-3333-3333-333333333333', true),
      throwsA(isA<StateError>()),
    );
  });

  test('Supabase oturumu yokken favori yazımı reddedilir', () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'public-anon-key-placeholder',
    );
    addTearDown(client.dispose);

    final repository = MechanicRepository(
      useSupabase: true,
      supabaseClient: client,
    );

    expect(repository.isConfigured, isTrue);
    expect(repository.uid, isNull);
    expect(await repository.favoriteIds().first, isEmpty);
    await expectLater(
      repository.setFavorite('33333333-3333-3333-3333-333333333333', true),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Aktif Supabase oturumu bulunamadı'),
        ),
      ),
    );
  });
}
