import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/profile/data/profile_repository.dart';
import 'package:king_auto/features/profile/presentation/profile_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('ProfileRepository oturumsuz/yapılandırmasız durumda güvenli hata verir',
      () async {
    final repo = ProfileRepository();
    expect(repo.isConfigured, isFalse);
    await expectLater(repo.fetchProfile(), throwsA(isA<StateError>()));
    await expectLater(
      repo.uploadAvatar(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileExtension: 'png',
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('ProfileRepository atanmamış role geçişi istemci sınırında da engeller',
      () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'public-anon-key-placeholder',
    );
    addTearDown(client.dispose);

    final repo = ProfileRepository(supabaseClient: client);
    const profile = ProfileModel(
      id: 'user-1',
      email: 'test@example.com',
      roles: [AppUserRole.customer],
    );

    await expectLater(
      repo.switchActiveRole(
        role: AppUserRole.mechanic,
        currentProfile: profile,
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      repo.switchActiveRole(
        role: AppUserRole.business,
        currentProfile: profile,
        businessId: 'biz-1',
      ),
      throwsA(isA<StateError>()),
    );
  });

  testWidgets('ProfileScreen oturumsuz durumda native boş durum gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ProfileScreen(repository: ProfileRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Oturum açılmadı'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('ProfileScreen çevrimdışı durumda hata görünümü gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          repository: ProfileRepository(),
          isOffline: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bağlantı yok'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);
  });

  testWidgets('ProfileScreen dolu profil, rol ve kısayolları native gösterir',
      (WidgetTester tester) async {
    const profile = ProfileModel(
      id: 'user-1',
      email: 'ahmet@example.com',
      firstName: 'Ahmet',
      lastName: 'Yılmaz',
      phone: '+90 555 000 0000',
      activeRole: AppUserRole.customer,
      roles: [AppUserRole.customer, AppUserRole.mechanic],
      businessMemberships: [
        BusinessMembershipSummary(
          businessId: 'biz-1',
          businessName: 'Maslak Oto',
          businessStatus: 'active',
          memberRole: 'owner',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          repository: ProfileRepository(),
          initialProfile: profile,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ahmet Yılmaz'), findsOneWidget);
    expect(find.text('ahmet@example.com'), findsOneWidget);
    expect(find.text('Aktif Rol'), findsOneWidget);
    expect(find.text('Müşteri'), findsWidgets);
    expect(find.text('Usta'), findsOneWidget);
    expect(find.text('Maslak Oto (owner)'), findsOneWidget);
    expect(find.text('Garajım'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Bildirim Tercihleri'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bildirim Tercihleri'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
