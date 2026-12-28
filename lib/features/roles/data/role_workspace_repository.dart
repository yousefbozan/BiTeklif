import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../profile/data/profile_model.dart';

class RoleWorkspaceData {
  const RoleWorkspaceData({
    required this.role,
    this.activeBusiness,
    this.primaryCount = 0,
    this.secondaryCount = 0,
    this.items = const [],
    this.canRejectServiceQuote = false,
    this.canConfirmValetHandover = false,
  });

  final AppUserRole role;
  final BusinessMembershipSummary? activeBusiness;
  final int primaryCount;
  final int secondaryCount;
  final List<RoleWorkspaceItem> items;
  final bool canRejectServiceQuote;
  final bool canConfirmValetHandover;
}

class RoleWorkspaceItem {
  const RoleWorkspaceItem({
    required this.title,
    required this.subtitle,
    required this.statusLabel,
  });

  final String title;
  final String subtitle;
  final String statusLabel;
}

class RoleWorkspaceRepository {
  RoleWorkspaceRepository({SupabaseClient? supabaseClient})
      : _supabaseClientOverride = supabaseClient;

  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _client =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  bool get isConfigured => _client != null;

  static String routeForRole(AppUserRole role) => switch (role) {
        AppUserRole.customer => '/workspace/customer',
        AppUserRole.mechanic => '/workspace/mechanic',
        AppUserRole.valet => '/workspace/valet',
        AppUserRole.business => '/workspace/business',
        AppUserRole.towTruck => '/workspace/tow-truck',
      };

  static bool isRoleAuthorized(
    ProfileModel profile,
    AppUserRole requiredRole, {
    String? businessId,
  }) {
    if (requiredRole == AppUserRole.business) {
      final targetId = businessId ?? profile.activeBusinessId;
      return profile.businessMemberships.any(
        (m) =>
            m.businessStatus == 'active' &&
            (targetId == null || m.businessId == targetId),
      );
    }
    return profile.roles.contains(requiredRole);
  }

  Future<RoleWorkspaceData> loadWorkspace(
    ProfileModel profile,
    AppUserRole role,
  ) async {
    if (!isRoleAuthorized(profile, role)) {
      throw StateError('Bu rol paneli için yetkiniz bulunmuyor.');
    }

    final client = _client;
    if (client == null || client.auth.currentUser == null) {
      throw StateError('Aktif Supabase oturumu bulunamadı.');
    }

    final uid = client.auth.currentUser!.id;
    switch (role) {
      case AppUserRole.customer:
        final vehicles = await client
            .from('vehicles')
            .select('id')
            .eq('owner_id', uid);
        final requests = await client
            .from('service_requests')
            .select('id, description, status')
            .eq('customer_id', uid)
            .order('created_at', ascending: false)
            .limit(5);
        final reqList = (requests as List<dynamic>).cast<Map<String, dynamic>>();
        return RoleWorkspaceData(
          role: role,
          primaryCount: (vehicles as List<dynamic>).length,
          secondaryCount: reqList.length,
          items: reqList
              .map(
                (r) => RoleWorkspaceItem(
                  title: (r['description'] as String?) ?? 'Servis Talebi',
                  subtitle: 'Müşteri talebi',
                  statusLabel: (r['status'] as String?) ?? 'submitted',
                ),
              )
              .toList(),
        );

      case AppUserRole.mechanic:
        final jobs = await client
            .from('service_jobs')
            .select('id, vehicle_label, status')
            .order('updated_at', ascending: false)
            .limit(8);
        final jobList = (jobs as List<dynamic>).cast<Map<String, dynamic>>();
        return RoleWorkspaceData(
          role: role,
          primaryCount: jobList.length,
          items: jobList
              .map(
                (j) => RoleWorkspaceItem(
                  title: (j['vehicle_label'] as String?) ?? 'Servis İş Emri',
                  subtitle: 'İş emri takibi',
                  statusLabel: (j['status'] as String?) ?? 'service_approved',
                ),
              )
              .toList(),
        );

      case AppUserRole.valet:
        final assignments = await client
            .from('valet_assignments')
            .select('id, status')
            .eq('driver_id', uid)
            .order('created_at', ascending: false)
            .limit(8);
        final list =
            (assignments as List<dynamic>).cast<Map<String, dynamic>>();
        return RoleWorkspaceData(
          role: role,
          primaryCount: list.length,
          items: list
              .map(
                (a) => RoleWorkspaceItem(
                  title: 'Vale Görevi',
                  subtitle: 'Atama: ${a['id']}',
                  statusLabel: (a['status'] as String?) ?? 'assigned',
                ),
              )
              .toList(),
        );

      case AppUserRole.business:
        final business = profile.businessMemberships.firstWhere(
          (m) =>
              m.businessStatus == 'active' &&
              (profile.activeBusinessId == null ||
                  m.businessId == profile.activeBusinessId),
        );
        final jobs = await client
            .from('service_jobs')
            .select('id, vehicle_label, status')
            .eq('business_id', business.businessId)
            .order('updated_at', ascending: false)
            .limit(8);
        final jobList = (jobs as List<dynamic>).cast<Map<String, dynamic>>();
        return RoleWorkspaceData(
          role: role,
          activeBusiness: business,
          primaryCount: jobList.length,
          items: jobList
              .map(
                (j) => RoleWorkspaceItem(
                  title: (j['vehicle_label'] as String?) ?? 'İşletme Kaydı',
                  subtitle: '${business.businessName} • ${business.memberRole}',
                  statusLabel: (j['status'] as String?) ?? 'service_approved',
                ),
              )
              .toList(),
        );

      case AppUserRole.towTruck:
        final towing = await client
            .from('towing_requests')
            .select('id, current_address, target_address, status')
            .order('created_at', ascending: false)
            .limit(8);
        final list = (towing as List<dynamic>).cast<Map<String, dynamic>>();
        return RoleWorkspaceData(
          role: role,
          primaryCount: list.length,
          items: list
              .map(
                (t) => RoleWorkspaceItem(
                  title:
                      '${t['current_address'] ?? ''} → ${t['target_address'] ?? ''}',
                  subtitle: 'Çekici talebi',
                  statusLabel: (t['status'] as String?) ?? 'created',
                ),
              )
              .toList(),
        );
    }
  }
}
