import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:king_auto/features/splash/presentation/splash_screen.dart';
import 'package:king_auto/features/auth/presentation/login_screen.dart';
import 'package:king_auto/features/auth/presentation/register_screen.dart';
import 'package:king_auto/features/auth/presentation/forgot_password_screen.dart';
import 'package:king_auto/features/home/presentation/home_screen.dart';
import 'package:king_auto/features/garage/presentation/garage_screen.dart';
import 'package:king_auto/features/vehicle/presentation/add_vehicle_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_selection_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_added_screen.dart';

void main() {
  testWidgets('Ana sayfa oturumsuzken örnek veri göstermez',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Araçlarınızı görmek için giriş yapın'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Ana sayfa native widgetlardan oluşur',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Merhaba'), findsOneWidget);
    expect(find.text('Aracınız için hizmetler'), findsOneWidget);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
  testWidgets('Karşılama ekranı native widgetlardan oluşur',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('King Auto'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Kayıt Ol'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Giriş ekranı native form alanlarını gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );

    expect(find.text('Hoş geldiniz'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Google ile giriş yap'), findsOneWidget);
    expect(find.text('Şifremi unuttum'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Kayıt ekranı tüm kullanıcı alanlarını gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RegisterScreen()),
    );

    expect(find.text('Ad'), findsOneWidget);
    expect(find.text('Soyad'), findsOneWidget);
    expect(find.text('E-posta'), findsOneWidget);
    expect(find.text('Telefon'), findsOneWidget);
    expect(find.text('Şifre'), findsOneWidget);
    expect(find.text('Şifre tekrar'), findsOneWidget);
    expect(find.text('Hesap Oluştur'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Şifre sıfırlama ekranı native form alanını gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ForgotPasswordScreen()),
    );

    expect(find.text('Şifrenizi sıfırlayın'), findsOneWidget);
    expect(find.text('Sıfırlama Bağlantısı Gönder'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Auth ekranlari dar ekranda tasmaz', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const MaterialApp(home: RegisterScreen()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const MaterialApp(home: ForgotPasswordScreen()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Garaj ekranı yapılandırma yokken nedeni gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GarageScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Yapılandırma eksik'),
      findsOneWidget,
    );
  });

  testWidgets('Araç ekleme ekranı native formu gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AddVehicleScreen()),
    );

    expect(find.text('Aracınızı garajınıza ekleyin.'), findsOneWidget);
    expect(find.text('Aracı kaydet'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Araç seçim ekranı native boş durumunu gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: VehicleSelectionScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Araç seçin'), findsOneWidget);
  });

  testWidgets('Araç eklendi ekranı native başarı durumunu gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: VehicleAddedScreen()),
    );

    expect(find.text('Araç eklendi'), findsOneWidget);
    expect(find.text('Garaja git'), findsOneWidget);
  });
}
