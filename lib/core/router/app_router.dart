import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/auth/presentation/forgot_password_screen.dart';
import 'package:king_auto/features/auth/presentation/login_screen.dart';
import 'package:king_auto/features/auth/presentation/password_recovery_screen.dart';
import 'package:king_auto/features/auth/presentation/register_screen.dart';
import 'package:king_auto/features/car_wash/presentation/car_wash_screen.dart';
import 'package:king_auto/features/garage/presentation/garage_screen.dart';
import 'package:king_auto/features/home/presentation/home_screen.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_chat_screen.dart';
import 'package:king_auto/features/maintenance/presentation/maintenance_history_screen.dart';
import 'package:king_auto/features/mechanics/presentation/mechanic_profile_screen.dart';
import 'package:king_auto/features/mechanics/presentation/mechanics_discovery_screen.dart';
import 'package:king_auto/features/mechanics/presentation/saved_mechanics_screen.dart';
import 'package:king_auto/features/messages/presentation/messages_screen.dart';
import 'package:king_auto/features/notifications/presentation/notifications_screen.dart';
import 'package:king_auto/features/profile/data/profile_model.dart';
import 'package:king_auto/features/profile/presentation/profile_screen.dart';
import 'package:king_auto/features/quotes/presentation/business_requests_screen.dart';
import 'package:king_auto/features/quotes/presentation/quote_comparison_screen.dart';
import 'package:king_auto/features/requests/data/service_request_model.dart';
import 'package:king_auto/features/requests/presentation/requests_screen.dart';
import 'package:king_auto/features/requests/presentation/service_request_screen.dart';
import 'package:king_auto/features/requests/presentation/service_selection_screen.dart';
import 'package:king_auto/features/reviews/presentation/reviews_screen.dart';
import 'package:king_auto/features/reviews/presentation/write_review_screen.dart';
import 'package:king_auto/features/roles/presentation/role_panels.dart';
import 'package:king_auto/features/roles/presentation/admin_management_screens.dart';
import 'package:king_auto/features/service_tracking/presentation/service_job_details_screen.dart';
import 'package:king_auto/features/service_tracking/presentation/service_jobs_screen.dart';
import 'package:king_auto/features/splash/presentation/splash_screen.dart';
import 'package:king_auto/features/towing/presentation/towing_requests_screen.dart';
import 'package:king_auto/features/towing/presentation/towing_tasks_screen.dart';
import 'package:king_auto/features/valet/presentation/valet_reservation_screen.dart';
import 'package:king_auto/features/valet/presentation/valet_reservations_screen.dart';
import 'package:king_auto/features/valet/presentation/valet_tasks_screen.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/presentation/add_vehicle_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_added_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_details_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_documents_screen.dart';
import 'package:king_auto/features/vehicle/presentation/vehicle_selection_screen.dart';

/// Addresses of the former design-catalog pages and the live screen that now
/// covers each of them.
const legacyRoutes = <String, String>{
  '/screen/02': '/auth/login',
  '/screen/62': '/auth/login',
  '/screen/03': '/auth/register',
  '/screen/04': '/auth/forgot',
  '/screen/08': '/screen/26',
  '/screen/49': '/screen/26',
  '/screen/10': '/screen/28',
  '/screen/12': '/screen/54',
  '/screen/13': '/screen/54',
  '/screen/16': '/screen/14',
  '/screen/67': '/screen/14',
  '/screen/68': '/screen/15',
  '/screen/18': '/screen/69',
  '/screen/17': '/screen/07?mode=inspection',
  '/screen/19': '/king-ai',
  '/screen/20': '/king-ai',
  '/screen/63': '/king-ai',
  '/screen/64': '/king-ai',
  '/screen/22': '/screen/09',
  '/screen/42': '/screen/09',
  '/screen/43': '/screen/09',
  '/screen/44': '/screen/09',
  '/screen/45': '/screen/09',
  '/screen/46': '/screen/09',
  '/screen/23': '/screen/21',
  '/screen/24': '/screen/21',
  '/screen/25': '/screen/21',
  '/screen/55': '/screen/21',
  '/screen/33': '/screen/07',
  '/screen/35': '/screen/07',
  '/screen/36': '/screen/07',
  '/screen/37': '/screen/07',
  '/screen/47': '/screen/07',
  '/screen/48': '/screen/07',
  '/screen/58': '/screen/07',
  '/screen/59': '/screen/07',
  '/screen/60': '/screen/07',
  '/screen/65': '/screen/07',
  '/screen/57': '/screen/38',
  '/screen/66': '/screen/41',
  '/screen/52': '/screen/32',
  '/screen/53': '/screen/32',
  '/screen/72': '/screen/32',
  '/screen/71': '/workspace/business',
  '/screen/75': '/workspace/business',
};

GoRoute _page(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(path: path, builder: (_, state) => build(state));

/// Sends the visitor to [fallback] when a required query parameter is missing.
GoRoute _pageWithId(String path, String parameter, String fallback,
        Widget Function(String id) build) =>
    GoRoute(
      path: path,
      redirect: (_, state) =>
          (state.uri.queryParameters[parameter] ?? '').isEmpty
              ? fallback
              : null,
      builder: (_, state) => build(state.uri.queryParameters[parameter]!),
    );

T? _extra<T>(GoRouterState state) => state.extra is T ? state.extra as T : null;

GoRouter createAppRouter({String initialLocation = '/welcome'}) => GoRouter(
      initialLocation: initialLocation,
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Sayfa bulunamadı')),
        body: AppStateView(
          icon: Icons.search_off_rounded,
          title: 'Bu sayfa bulunamadı',
          description: 'Bağlantı eski veya hatalı olabilir.',
          actionLabel: 'Ana sayfaya dön',
          onAction: () => context.go('/'),
        ),
      ),
      routes: [
        GoRoute(
          path: '/welcome',
          redirect: (_, __) =>
              SupabaseConfig.client?.auth.currentUser == null ? null : '/',
          builder: (_, __) => const SplashScreen(),
        ),
        _page('/', (_) => const HomeScreen()),
        _page('/auth/login', (_) => const LoginScreen()),
        _page('/auth/register', (_) => const RegisterScreen()),
        _page('/auth/forgot', (_) => const ForgotPasswordScreen()),
        _page('/auth/callback', (_) => const AuthCallbackScreen()),
        _page('/auth/update-password', (_) => const PasswordRecoveryScreen()),
        _page('/king-ai', (_) => const KingAiChatScreen()),
        _page('/screen/01', (_) => const SplashScreen()),
        _page('/screen/05', (_) => const LoginScreen()),
        _page('/screen/06',
            (state) => AddVehicleScreen(vehicle: _extra<VehicleModel>(state))),
        _page(
            '/screen/07',
            (state) => MechanicsDiscoveryScreen(
                mode: state.uri.queryParameters['mode'])),
        GoRoute(
          path: '/screen/09',
          pageBuilder: (context, state) => CustomTransitionPage<void>(
            key: state.pageKey,
            child: ServiceRequestScreen(
              categoryId: state.uri.queryParameters['category'],
              businessId: state.uri.queryParameters['business'],
              draft: _extra<ServiceRequestModel>(state),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
        _page(
            '/screen/11',
            (state) => ValetReservationScreen(
                requestId: state.uri.queryParameters['request'])),
        _page('/screen/14', (_) => const TowingRequestsScreen()),
        _page('/screen/15', (_) => const CarWashScreen()),
        _page('/screen/21', (_) => const RequestsScreen()),
        _page('/screen/26', (_) => const GarageScreen()),
        _page(
            '/screen/27',
            (state) =>
                VehicleDetailsScreen(vehicle: _extra<VehicleModel>(state))),
        _page(
            '/screen/28',
            (state) => MaintenanceHistoryScreen(
                vehicleId: state.uri.queryParameters['vehicle'])),
        _page(
            '/screen/29',
            (state) => QuoteComparisonScreen(
                  request: _extra<ServiceRequestModel>(state),
                  requestId: state.uri.queryParameters['id'],
                )),
        _pageWithId('/screen/30', 'mechanic', '/screen/07',
            (id) => ReviewsScreen(mechanicId: id)),
        _pageWithId('/screen/31', 'job', '/service-tracking',
            (id) => WriteReviewScreen(jobId: id)),
        _page('/screen/32', (_) => const ProfileScreen()),
        _pageWithId('/screen/34', 'id', '/screen/07',
            (id) => MechanicProfileScreen(mechanicId: id)),
        _page('/screen/38', (state) {
          final id = state.uri.queryParameters['id'] ?? '';
          return id.isEmpty
              ? const MessagesScreen()
              : ConversationScreen(conversationId: id);
        }),
        _page('/screen/39', (_) => const NotificationsScreen()),
        _page('/screen/40', (_) => const VehicleSelectionScreen()),
        _page('/screen/41', (_) => const ServiceSelectionScreen()),
        _page('/screen/54', (_) => const ValetReservationsScreen()),
        _page('/screen/56', (_) => const VehicleAddedScreen()),
        _page('/screen/61', (_) => const SavedMechanicsScreen()),
        _page('/screen/69',
            (_) => const ValetReservationScreen(inspection: true)),
        _pageWithId('/vehicle-documents', 'vehicle', '/screen/26',
            (id) => VehicleDocumentsScreen(vehicleId: id)),
        _page(
            '/service-tracking',
            (state) => ServiceJobsScreen(
                businessId: state.uri.queryParameters['business'])),
        _page(
            '/service-tracking/:jobId',
            (state) =>
                ServiceJobDetailsScreen(jobId: state.pathParameters['jobId']!)),
        _page('/workspace/customer',
            (_) => const RoleWorkspaceScreen(role: AppUserRole.customer)),
        _page('/workspace/mechanic',
            (_) => const RoleWorkspaceScreen(role: AppUserRole.mechanic)),
        _page('/workspace/valet',
            (_) => const RoleWorkspaceScreen(role: AppUserRole.valet)),
        _page('/workspace/valet/tasks', (_) => const ValetTasksScreen()),
        _page('/workspace/business',
            (_) => const RoleWorkspaceScreen(role: AppUserRole.business)),
        _pageWithId(
          '/workspace/business/members',
          'business',
          '/workspace/business',
          (id) => BusinessMemberManagementScreen(businessId: id),
        ),
        _page('/admin/partner-applications',
            (_) => const PartnerApplicationApprovalScreen()),
        _page('/workspace/tow-truck',
            (_) => const RoleWorkspaceScreen(role: AppUserRole.towTruck)),
        _page('/workspace/tow-truck/tasks', (_) => const TowingTasksScreen()),
        _pageWithId('/workspace/requests', 'business', '/screen/32',
            (id) => BusinessRequestsScreen(businessId: id)),
        for (final route in legacyRoutes.entries)
          GoRoute(path: route.key, redirect: (_, __) => route.value),
      ],
    );

final appRouter = createAppRouter();
