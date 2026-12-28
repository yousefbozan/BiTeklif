import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:king_auto/features/valet/presentation/demo_valet_flow.dart';
import 'package:king_auto/features/home/presentation/home_screen.dart';
import 'package:king_auto/features/catalog/presentation/screen_catalog.dart';
import 'package:king_auto/features/splash/presentation/splash_screen.dart';
import 'package:king_auto/features/auth/presentation/login_screen.dart';
import 'package:king_auto/features/mechanics/presentation/mechanics_discovery_screen.dart';
import 'package:king_auto/features/garage/presentation/garage_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_details_screen.dart';
import 'package:king_auto/features/maintenance/presentation/maintenance_history_screen.dart';
import 'package:king_auto/features/quotes/presentation/quote_comparison_screen.dart';
import 'package:king_auto/features/reviews/presentation/reviews_screen.dart';
import 'package:king_auto/features/reviews/presentation/write_review_screen.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/profile/presentation/profile_screen.dart';
import 'package:king_auto/features/roles/presentation/role_panels.dart';
import 'package:king_auto/features/mechanics/presentation/saved_mechanics_screen.dart';
import 'package:king_auto/features/mechanics/presentation/mechanic_profile_screen.dart';
import 'package:king_auto/features/mechanics/data/mechanic_model.dart';
import 'package:king_auto/features/requests/presentation/requests_screen.dart';
import 'package:king_auto/features/requests/presentation/service_request_screen.dart';
import 'package:king_auto/features/requests/data/service_request_model.dart';
import 'package:king_auto/features/valet/presentation/valet_reservation_screen.dart';
import 'package:king_auto/features/valet/presentation/valet_reservations_screen.dart';
import 'package:king_auto/features/valet/presentation/transport_reservation_screen.dart';
import 'package:king_auto/features/partners/presentation/partner_service_screen.dart';
import 'package:king_auto/features/service_tracking/presentation/service_jobs_screen.dart';
import 'package:king_auto/features/service_tracking/presentation/service_job_details_screen.dart';
import 'package:king_auto/features/auth/presentation/register_screen.dart';
import 'package:king_auto/features/auth/presentation/forgot_password_screen.dart';
import 'package:king_auto/features/auth/presentation/password_recovery_screen.dart';
import 'package:king_auto/features/vehicle/presentation/add_vehicle_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_selection_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_added_screen.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_chat_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      name: 'welcome',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/auth/login',
      name: 'auth_login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/auth/register',
      name: 'auth_register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/auth/forgot',
      name: 'auth_forgot',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/auth/callback',
      name: 'auth_callback',
      builder: (context, state) => const AuthCallbackScreen(),
    ),
    GoRoute(
      path: '/auth/update-password',
      name: 'auth_update_password',
      builder: (context, state) => const PasswordRecoveryScreen(),
    ),
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/king-ai',
      name: 'king_ai',
      builder: (context, state) => const KingAiChatScreen(),
    ),
    GoRoute(
      path: '/screen/01',
      name: 'screen_01',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/screen/05',
      name: 'screen_05',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/screen/07',
      name: 'screen_07',
      builder: (context, state) => const MechanicsDiscoveryScreen(),
    ),
    GoRoute(
      path: '/screen/26',
      name: 'screen_26',
      builder: (context, state) => const GarageScreen(),
    ),
    GoRoute(
      path: '/screen/27',
      name: 'screen_27',
      builder: (context, state) => VehicleDetailsScreen(
        vehicle:
            state.extra is VehicleModel ? state.extra as VehicleModel : null,
      ),
    ),
    GoRoute(
      path: '/screen/06',
      name: 'screen_06',
      builder: (context, state) => AddVehicleScreen(
        vehicle:
            state.extra is VehicleModel ? state.extra as VehicleModel : null,
      ),
    ),
    GoRoute(
      path: '/screen/40',
      name: 'screen_40',
      builder: (context, state) => const VehicleSelectionScreen(),
    ),
    GoRoute(
      path: '/screen/56',
      name: 'screen_56',
      builder: (context, state) => const VehicleAddedScreen(),
    ),
    GoRoute(
      path: '/screen/28',
      name: 'screen_28',
      builder: (context, state) => const MaintenanceHistoryScreen(),
    ),
    GoRoute(
      path: '/screen/29',
      name: 'screen_29',
      builder: (context, state) => QuoteComparisonScreen(
        request: state.extra is ServiceRequestModel
            ? state.extra! as ServiceRequestModel
            : null,
      ),
    ),
    GoRoute(
      path: '/screen/30',
      name: 'screen_30',
      builder: (context, state) => const ReviewsScreen(),
    ),
    GoRoute(
      path: '/screen/31',
      name: 'screen_31',
      builder: (context, state) => const WriteReviewScreen(),
    ),
    GoRoute(
      path: '/screen/32',
      name: 'screen_32',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/screen/61',
      name: 'screen_61',
      builder: (context, state) => const SavedMechanicsScreen(),
    ),
    GoRoute(
      path: '/screen/34',
      name: 'screen_34',
      builder: (context, state) => state.extra is MechanicModel
          ? MechanicProfileScreen(mechanic: state.extra! as MechanicModel)
          : const MechanicsDiscoveryScreen(),
    ),
    GoRoute(
      path: '/screen/21',
      name: 'screen_21',
      builder: (context, state) => useDemoMobility ? const DemoRequestsScreen() : const RequestsScreen(),
    ),
    GoRoute(
      path: '/screen/11',
      name: 'screen_11',
      builder: (context, state) => ValetReservationScreen(
        requestId: state.extra is String ? state.extra as String : null,
      ),
    ),
    GoRoute(
      path: '/screen/12',
      name: 'screen_12',
      builder: (context, state) => TransportReservationScreen(
        valetReservationId: state.uri.queryParameters['reservationId'] ?? '',
      ),
    ),
    GoRoute(
      path: '/screen/54',
      name: 'screen_54',
      builder: (context, state) => const ValetReservationsScreen(),
    ),
    GoRoute(
      path: '/screen/14',
      name: 'screen_14',
      builder: (context, state) =>
          const PartnerServiceScreen(type: PartnerServiceType.towing),
    ),
    GoRoute(
      path: '/screen/15',
      name: 'screen_15',
      builder: (context, state) =>
          const PartnerServiceScreen(type: PartnerServiceType.carWash),
    ),
    GoRoute(
      path: '/screen/69',
      name: 'screen_69',
      builder: (context, state) =>
          const PartnerServiceScreen(type: PartnerServiceType.inspection),
    ),
    GoRoute(
      path: '/service-tracking',
      name: 'service_tracking',
      builder: (context, state) => const ServiceJobsScreen(),
    ),
    GoRoute(
      path: '/service-tracking/:jobId',
      name: 'service_tracking_detail',
      builder: (context, state) => ServiceJobDetailsScreen(
        jobId: state.pathParameters['jobId']!,
      ),
    ),
    GoRoute(
      path: '/workspace/customer',
      name: 'workspace_customer',
      builder: (context, state) =>
          const RoleWorkspaceScreen(role: AppUserRole.customer),
    ),
    GoRoute(
      path: '/workspace/mechanic',
      name: 'workspace_mechanic',
      builder: (context, state) =>
          const RoleWorkspaceScreen(role: AppUserRole.mechanic),
    ),
    GoRoute(
      path: '/workspace/valet',
      name: 'workspace_valet',
      builder: (context, state) =>
          const RoleWorkspaceScreen(role: AppUserRole.valet),
    ),
    GoRoute(
      path: '/workspace/business',
      name: 'workspace_business',
      builder: (context, state) =>
          const RoleWorkspaceScreen(role: AppUserRole.business),
    ),
    GoRoute(
      path: '/workspace/tow-truck',
      name: 'workspace_tow_truck',
      builder: (context, state) =>
          const RoleWorkspaceScreen(role: AppUserRole.towTruck),
    ),
    GoRoute(
      path: '/screen/09',
      name: 'screen_09',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const ServiceRequestScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
        transitionDuration: const Duration(milliseconds: 320),
      ),
    ),
    for (final screen in figmaScreens)
      if (screen.route != '/' &&
          screen.route != '/screen/01' &&
          screen.route != '/screen/05' &&
          screen.route != '/screen/07' &&
          screen.route != '/screen/26' &&
          screen.route != '/screen/27' &&
          screen.route != '/screen/28' &&
          screen.route != '/screen/29' &&
          screen.route != '/screen/30' &&
          screen.route != '/screen/31' &&
          screen.route != '/screen/32' &&
          screen.route != '/screen/61' &&
          screen.route != '/screen/34' &&
          screen.route != '/screen/21' &&
          screen.route != '/screen/11' &&
          screen.route != '/screen/12' &&
          screen.route != '/screen/54' &&
          screen.route != '/screen/14' &&
          screen.route != '/screen/15' &&
          screen.route != '/screen/69' &&
          screen.route != '/screen/09' &&
          screen.route != '/screen/06' &&
          screen.route != '/screen/40' &&
          screen.route != '/screen/56')
        GoRoute(
          path: screen.route,
          name: 'screen_${screen.number}',
          builder: (context, state) => ScreenCatalogPage(
            number: screen.number,
            title: screen.title,
          ),
        ),
  ],
);
