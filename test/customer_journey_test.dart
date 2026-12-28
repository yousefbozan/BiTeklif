import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/profile/data/profile_repository.dart';
import 'package:king_auto/features/quotes/presentation/quote_comparison_screen.dart';
import 'package:king_auto/features/roles/data/role_workspace_repository.dart';
import 'package:king_auto/features/roles/presentation/role_panels.dart';
import 'package:king_auto/features/service_tracking/presentation/service_jobs_screen.dart';

void main() {
  testWidgets('Müşteri rol paneli uçtan uca akış kısayollarını gösterir',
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

    for (final title in [
      'Garajım ve Araçlarım',
      'Usta ve Servis Keşfet',
      'Servis Talebi Oluştur',
      'Taleplerim ve Teklifler',
      'İş Takibi ve Teslimat',
      'Vale Rezervasyonları',
      'Çekici Hizmeti',
    ]) {
      await tester.scrollUntilVisible(find.text(title), 120,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
    }
    expect(find.textContaining('Beklemede'), findsNothing);
  });

  testWidgets('ServiceJobsScreen oturumsuz ve çevrimdışı durumları yönetir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ServiceJobsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taleplerime Git'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: ServiceJobsScreen(isOffline: true)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Çevrimdışı moddasınız. Bağlantı sağlanınca yenileyin.'),
      findsOneWidget,
    );
  });

  testWidgets('QuoteComparisonScreen boş talep durumunda güvenli mesaj gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: QuoteComparisonScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Talep bilgisi bulunamadı.'), findsOneWidget);
  });
}
