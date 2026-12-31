import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/core/router/app_router.dart';
import 'package:king_auto/features/home/presentation/home_screen.dart';
import 'package:king_auto/features/king_ai/data/king_ai_client.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_fab.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/roles/data/role_workspace_repository.dart';
import 'package:king_auto/features/roles/presentation/role_panels.dart';

void _smallScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 568);
  addTearDown(tester.view.reset);
}

void main() {
  for (final role in AppUserRole.values) {
    testWidgets('AI butonu ${role.label} panelinde içerikle çakışmaz',
        (tester) async {
      _smallScreen(tester);
      const membership = BusinessMembershipSummary(
        businessId: 'b1',
        businessName: 'Örnek Oto Servis ve Bakım Merkezi',
        businessStatus: 'active',
        memberRole: 'owner',
      );
      await tester.pumpWidget(MaterialApp(
        home: RoleWorkspaceScreen(
          role: role,
          initialProfile: const ProfileModel(
            id: 'u1',
            email: 'u1@example.com',
            roles: AppUserRole.values,
            businessMemberships: [membership],
          ),
          initialData: RoleWorkspaceData(
            role: role,
            activeBusiness: membership,
            items: [
              for (var i = 0; i < 8; i++)
                RoleWorkspaceItem(
                  title: 'Kayıt $i',
                  subtitle: 'Uzun bir açıklama metni',
                  statusLabel: 'Ek işlem için müşteri onayı bekleniyor',
                ),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.build_rounded), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Kayıt 7'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final fab = tester.getRect(find.byType(FloatingActionButton));
      final last = tester.getRect(find.ancestor(
          of: find.text('Kayıt 7'), matching: find.byType(ListTile)));
      expect(fab.overlaps(last), isFalse);
      expect(fab.right, lessThanOrEqualTo(320));
      expect(fab.bottom, lessThanOrEqualTo(568));
    });
  }

  testWidgets('AI butonu alt menünün üstünde durur', (tester) async {
    _smallScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final fab = tester.getRect(find.byType(FloatingActionButton));
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(fab.bottom, lessThanOrEqualTo(bar.top));
    expect(fab.center.dx, greaterThan(160));
  });

  testWidgets('Klavye açılınca AI butonu gizlenir', (tester) async {
    _smallScreen(tester);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(floatingActionButton: KingAiFab(), body: TextField())));
    expect(find.byType(FloatingActionButton), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  for (final state in [
    KingAiAvailability.signedOut,
    KingAiAvailability.notConfigured,
  ]) {
    testWidgets('AI butonu ${state.name} durumunda uyarı verir',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(floatingActionButton: KingAiFab(availability: state))));
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      expect(find.text(state.message), findsOneWidget);
    });
  }

  testWidgets('Eski adresler canlı ekranlara yönlenir, bilinmeyen adres 404',
      (tester) async {
    final router = createAppRouter(initialLocation: '/');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    for (final route in legacyRoutes.entries) {
      router.go(route.key);
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.toString(),
          route.value,
          reason: route.key);
      expect(find.text('Bu sayfa bulunamadı'), findsNothing,
          reason: route.key);
      expect(tester.takeException(), isNull, reason: route.key);
    }
    router.go('/screen/34');
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/screen/07');
    router.go('/screen/77');
    await tester.pumpAndSettle();
    expect(find.text('Bu sayfa bulunamadı'), findsOneWidget);
  });
}
