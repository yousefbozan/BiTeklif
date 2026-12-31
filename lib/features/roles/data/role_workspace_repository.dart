import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../profile/data/profile_model.dart';
import '../../requests/data/service_request_model.dart';
import '../../service_tracking/data/service_job_model.dart';
import '../../towing/data/towing_repository.dart';
import '../../valet/data/valet_model.dart';

class RoleWorkspaceData {
  const RoleWorkspaceData({
    required this.role,
    this.activeBusiness,
    this.primaryCount = 0,
    this.secondaryCount = 0,
    this.items = const [],
  });

  final AppUserRole role;
  final BusinessMembershipSummary? activeBusiness;
  final int primaryCount;
  final int secondaryCount;
  final List<RoleWorkspaceItem> items;
}

class RoleWorkspaceItem {
  const RoleWorkspaceItem({
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    this.route,
  });

  final String title;
  final String subtitle;
  final String statusLabel;
  final String? route;
}

/// What a mechanic or business administrator may edit about their listing.
class MechanicListing {
  const MechanicListing({
    required this.displayName,
    this.bio,
    this.specializations = const [],
    this.startingPrice,
  });

  final String displayName;
  final String? bio;
  final List<String> specializations;
  final double? startingPrice;
}

class BusinessListing {
  const BusinessListing({this.address, this.workingHours = const {}});

  final String? address;

  /// Day key (`mon`…`sun`) → `09:00-18:00`; a missing day is closed.
  final Map<String, String> workingHours;

  static final _range =
      RegExp(r'^([01]\d|2[0-3]):[0-5]\d-([01]\d|2[0-3]):[0-5]\d$');

  static String? validateHours(String value) {
    final text = value.replaceAll(' ', '');
    if (text.isEmpty) return null;
    if (!_range.hasMatch(text)) return 'Örnek biçim: 09:00-18:00';
    final parts = text.split('-');
    return parts.first.compareTo(parts.last) >= 0
        ? 'Kapanış, açılıştan sonra olmalı.'
        : null;
  }

  Map<String, dynamic> hoursToJson() => {
        for (final day in workingHours.entries)
          if (day.value.trim().isNotEmpty)
            day.key: {
              'open': day.value.replaceAll(' ', '').split('-').first,
              'close': day.value.replaceAll(' ', '').split('-').last,
            },
      };
}

class BusinessMemberRecord {
  const BusinessMemberRecord({
    required this.userId,
    required this.email,
    required this.role,
    required this.status,
  });

  final String userId;
  final String email;
  final String role;
  final String status;

  factory BusinessMemberRecord.fromMap(Map<String, dynamic> map) =>
      BusinessMemberRecord(
        userId: map['user_id'] as String? ?? '',
        email: map['email'] as String? ?? 'E-posta bilgisi yok',
        role: map['role'] as String? ?? 'staff',
        status: map['status'] as String? ?? 'unknown',
      );
}

class PartnerRoleApplication {
  const PartnerRoleApplication({
    required this.id,
    required this.email,
    required this.requestedRole,
    required this.note,
    this.businessName,
  });

  final String id;
  final String email;
  final String requestedRole;
  final String note;
  final String? businessName;

  factory PartnerRoleApplication.fromMap(Map<String, dynamic> map) =>
      PartnerRoleApplication(
        id: map['id'] as String? ?? '',
        email: map['email'] as String? ?? 'E-posta bilgisi yok',
        requestedRole: map['requested_role'] as String? ?? '',
        note: map['note'] as String? ?? '',
        businessName: map['business_name'] as String?,
      );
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

  SupabaseClient _requireSession() {
    final client = _client;
    if (client == null || client.auth.currentUser == null) {
      throw StateError('Aktif Supabase oturumu bulunamadı.');
    }
    return client;
  }

  Future<RoleWorkspaceData> loadWorkspace(
    ProfileModel profile,
    AppUserRole role,
  ) async {
    if (!isRoleAuthorized(profile, role)) {
      throw StateError('Bu rol paneli için yetkiniz bulunmuyor.');
    }
    final client = _requireSession();
    final uid = client.auth.currentUser!.id;
    switch (role) {
      case AppUserRole.customer:
        final vehicles =
            await client.from('vehicles').count().eq('owner_id', uid);
        final requestCount = await client
            .from('service_requests')
            .count()
            .eq('customer_id', uid);
        final requests = await client
            .from('service_requests')
            .select('id, description, status, service_categories(name)')
            .eq('customer_id', uid)
            .order('created_at', ascending: false)
            .limit(5);
        return RoleWorkspaceData(
          role: role,
          primaryCount: vehicles,
          secondaryCount: requestCount,
          items: [
            for (final row in requests)
              RoleWorkspaceItem(
                title: row['description'] as String? ?? 'Servis talebi',
                subtitle: row['service_categories'] is Map
                    ? row['service_categories']['name'] as String
                    : 'Servis talebi',
                statusLabel: requestStatusLabel(
                    ServiceRequestModel.statusFromSupabase(
                        row['status'] as String?)),
                route: '/screen/29?id=${row['id']}',
              ),
          ],
        );

      case AppUserRole.mechanic:
        final own = await client
            .from('mechanic_profiles')
            .select('id')
            .eq('user_id', uid)
            .maybeSingle();
        // Without this filter the caller's own jobs as a customer would show.
        if (own == null) return RoleWorkspaceData(role: role);
        return _jobs(client, role, 'mechanic_profile_id', own['id'] as String);

      case AppUserRole.business:
        final business = profile.businessMemberships.firstWhere(
          (m) =>
              m.businessStatus == 'active' &&
              (profile.activeBusinessId == null ||
                  m.businessId == profile.activeBusinessId),
        );
        return _jobs(client, role, 'business_id', business.businessId,
            business: business);

      case AppUserRole.valet:
        final rows = await client.rpc('list_valet_tasks') as List;
        final tasks = rows
            .cast<Map<String, dynamic>>()
            .map(ValetTask.fromMap)
            .where((task) => !task.isFinished)
            .toList();
        return RoleWorkspaceData(
          role: role,
          primaryCount: tasks.where((task) => task.isMine).length,
          secondaryCount: tasks.where((task) => !task.isMine).length,
          items: [
            for (final task in tasks.take(8))
              RoleWorkspaceItem(
                title: '${task.pickupAddress} → ${task.destination}',
                subtitle: task.vehicleLabel ?? 'Vale görevi',
                statusLabel:
                    task.isMine ? valetStatusLabel(task.status) : 'Açık talep',
                route: '/workspace/valet/tasks',
              ),
          ],
        );

      case AppUserRole.towTruck:
        final rows = await client.rpc('list_towing_tasks') as List;
        final tasks = rows
            .cast<Map<String, dynamic>>()
            .map(TowingTask.fromMap)
            .where((task) => task.request.status != 'completed')
            .toList();
        return RoleWorkspaceData(
          role: role,
          primaryCount: tasks.where((task) => task.isMine).length,
          secondaryCount: tasks.where((task) => !task.isMine).length,
          items: [
            for (final task in tasks.take(8))
              RoleWorkspaceItem(
                title:
                    '${task.request.currentAddress} → ${task.request.targetAddress}',
                subtitle: task.vehicleLabel ?? 'Çekici talebi',
                statusLabel: towingStatusLabel(task.request.status),
                route: '/workspace/tow-truck/tasks',
              ),
          ],
        );
    }
  }

  Future<RoleWorkspaceData> _jobs(
    SupabaseClient client,
    AppUserRole role,
    String column,
    String id, {
    BusinessMembershipSummary? business,
  }) async {
    final active = await client
        .from('service_jobs')
        .count()
        .eq(column, id)
        .neq('status', 'delivered_to_customer');
    final jobs = await client
        .from('service_jobs')
        .select('id, vehicle_label, business_name, status')
        .eq(column, id)
        .order('updated_at', ascending: false)
        .limit(8);
    return RoleWorkspaceData(
      role: role,
      activeBusiness: business,
      primaryCount: active,
      items: [
        for (final job in jobs)
          RoleWorkspaceItem(
            title: job['vehicle_label'] as String? ?? 'Servis iş emri',
            subtitle: job['business_name'] as String? ?? 'İş emri',
            statusLabel: serviceJobStatusLabel(job['status'] as String? ?? ''),
            route: '/service-tracking/${job['id']}',
          ),
      ],
    );
  }

  Future<MechanicListing> fetchMechanicListing() async {
    final client = _requireSession();
    final row = await client
        .from('mechanic_profiles')
        .select('display_name, bio, specializations, starting_price')
        .eq('user_id', client.auth.currentUser!.id)
        .maybeSingle();
    if (row == null) {
      throw StateError(
          'Usta profiliniz henüz oluşturulmamış. Başvurunuz onaylandığında düzenleyebilirsiniz.');
    }
    return MechanicListing(
      displayName: row['display_name'] as String? ?? '',
      bio: row['bio'] as String?,
      specializations:
          List<String>.from(row['specializations'] as List? ?? const []),
      startingPrice: (row['starting_price'] as num?)?.toDouble(),
    );
  }

  Future<void> saveMechanicListing(MechanicListing listing) =>
      _requireSession().rpc('update_my_mechanic_profile', params: {
        'p_display_name': listing.displayName,
        'p_bio': listing.bio,
        'p_specializations': listing.specializations,
        'p_starting_price': listing.startingPrice,
      });

  Future<BusinessListing> fetchBusinessListing(String businessId) async {
    final row = await _requireSession()
        .from('businesses')
        .select('address, working_hours')
        .eq('id', businessId)
        .single();
    final hours = row['working_hours'];
    return BusinessListing(
      address: row['address'] as String?,
      workingHours: {
        if (hours is Map)
          for (final day in hours.entries)
            if (day.value is Map)
              '${day.key}': '${day.value['open']}-${day.value['close']}',
      },
    );
  }

  Future<void> saveBusinessListing(
          String businessId, BusinessListing listing) =>
      _requireSession().rpc('update_business_listing', params: {
        'p_business_id': businessId,
        'p_address': listing.address,
        'p_working_hours': listing.hoursToJson(),
      });

  Future<List<BusinessMemberRecord>> listBusinessMembers(
    String businessId,
  ) async {
    final result = await _requireSession().rpc(
      'list_business_members',
      params: {'p_business_id': businessId},
    );
    return (result as List)
        .cast<Map<String, dynamic>>()
        .map(BusinessMemberRecord.fromMap)
        .toList();
  }

  Future<void> suspendBusinessMember(String businessId, String userId) async {
    await _requireSession().rpc('suspend_business_member', params: {
      'p_business_id': businessId,
      'p_member_user_id': userId,
    });
  }

  Future<void> removeBusinessMember(String businessId, String userId) async {
    await _requireSession().rpc('remove_business_member', params: {
      'p_business_id': businessId,
      'p_member_user_id': userId,
    });
  }

  Future<List<PartnerRoleApplication>> listPendingPartnerApplications() async {
    final result =
        await _requireSession().rpc('list_pending_partner_role_applications');
    return (result as List)
        .cast<Map<String, dynamic>>()
        .map(PartnerRoleApplication.fromMap)
        .toList();
  }

  Future<void> decidePartnerApplication(
      String applicationId, String decision) async {
    await _requireSession().rpc('decide_partner_role_application', params: {
      'p_application_id': applicationId,
      'p_decision': decision,
    });
  }
}
