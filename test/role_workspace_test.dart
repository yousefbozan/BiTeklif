import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/profile/data/profile_repository.dart';
import 'package:king_auto/features/roles/data/role_workspace_repository.dart';
import 'package:king_auto/features/roles/presentation/role_panels.dart';

void main() {
  test('RoleWorkspaceRepository rol rotaları ve yetki kontrolünü doğrular', () {
    expect(
      RoleWorkspaceRepository.routeForRole(AppUserRole.customer),
      '/workspace/customer',
    );
    expect(
      RoleWorkspaceRepository.routeForRole(AppUserRole.mechanic),
      '/workspace/mechanic',
    );
    expect(
      RoleWorkspaceRepository.routeForRole(AppUserRole.valet),
      '/workspace/valet',
    );
    expect(
      RoleWorkspaceRepository.routeForRole(AppUserRole.business),
      '/workspace/business',
    );
    expect(
      RoleWorkspaceRepository.routeForRole(AppUserRole.towTruck),
      '/workspace/tow-truck',
    );

    const customerOnly = ProfileModel(
      id: 'u1',
      email: 'u1@example.com',
      roles: [AppUserRole.customer],
    );
    expect(
      RoleWorkspaceRepository.isRoleAuthorized(customerOnly, AppUserRole.customer),
      isTrue,
    );
    expect(
      RoleWorkspaceRepository.isRoleAuthorized(customerOnly, AppUserRole.mechanic),
      isFalse,
    );
    expect(
      RoleWorkspaceRepository.isRoleAuthorized(customerOnly, AppUserRole.business),
      isFalse,
    );
  });

  test('RoleWorkspaceRepository yetkisiz rol veri yüklemesini engeller', () async {
    final repo = RoleWorkspaceRepository();
    const customerOnly = ProfileModel(
      id: 'u1',
      email: 'u1@example.com',
      roles: [AppUserRole.customer],
    );

    await expectLater(
      repo.loadWorkspace(customerOnly, AppUserRole.valet),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('yetkiniz bulunmuyor'),
        ),
      ),
    );
  });

  testWidgets('RoleWorkspaceScreen oturumsuz durumda giriş çağrısı gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoleWorkspaceScreen(
          role: AppUserRole.mechanic,
          profileRepository: ProfileRepository(),
          workspaceRepository: RoleWorkspaceRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Usta Paneli'), findsOneWidget);
    expect(find.text('Oturum açılmadı'), findsOneWidget);
  });

  testWidgets('RoleWorkspaceScreen yetkisiz rolü engeller',
      (WidgetTester tester) async {
    const customerOnly = ProfileModel(
      id: 'u1',
      email: 'u1@example.com',
      roles: [AppUserRole.customer],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RoleWorkspaceScreen(
          role: AppUserRole.towTruck,
          profileRepository: ProfileRepository(),
          workspaceRepository: RoleWorkspaceRepository(),
          initialProfile: customerOnly,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Yetkisiz Rol Erişimi'), findsOneWidget);
    expect(find.text('Profile Dön'), findsOneWidget);
  });

  testWidgets(
      'RoleWorkspaceScreen vale panelinde confirm_pickup/confirm_return beklemede gösterir',
      (WidgetTester tester) async {
    const valetProfile = ProfileModel(
      id: 'u2',
      email: 'valet@example.com',
      activeRole: AppUserRole.valet,
      roles: [AppUserRole.customer, AppUserRole.valet],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RoleWorkspaceScreen(
          role: AppUserRole.valet,
          profileRepository: ProfileRepository(),
          workspaceRepository: RoleWorkspaceRepository(),
          initialProfile: valetProfile,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vale Paneli'), findsOneWidget);
    expect(
      find.text('Teslim / İade Onayı (confirm_pickup / confirm_return) • Beklemede'),
      findsOneWidget,
    );
    expect(find.text('Beklemede'), findsWidgets);
  });

  testWidgets(
      'RoleWorkspaceScreen müşteri panelinde reject_service_quote beklemede gösterir',
      (WidgetTester tester) async {
    const customerProfile = ProfileModel(
      id: 'u1',
      email: 'cust@example.com',
      activeRole: AppUserRole.customer,
      roles: [AppUserRole.customer],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RoleWorkspaceScreen(
          role: AppUserRole.customer,
          profileRepository: ProfileRepository(),
          workspaceRepository: RoleWorkspaceRepository(),
          initialProfile: customerProfile,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Müşteri Paneli'), findsOneWidget);
    expect(
      find.text('Teklif Reddetme (reject_service_quote) • Beklemede'),
      findsOneWidget,
    );
  });
}
