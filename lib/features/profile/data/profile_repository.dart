import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../auth/data/auth_repository.dart';
import 'profile_model.dart';

class ProfileRepository {
  ProfileRepository({SupabaseClient? supabaseClient})
      : _supabaseClientOverride = supabaseClient;

  static const avatarBucket = 'sanai360-avatars';
  static const maxAvatarBytes = 5242880; // 5 MiB

  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _client =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  bool get isConfigured => _client != null;

  String? get currentUid {
    try {
      return _client?.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase yapılandırması eksik.');
    }
    if (client.auth.currentUser == null) {
      throw StateError('Aktif Supabase oturumu bulunamadı.');
    }
    return client;
  }

  Future<ProfileModel> fetchProfile() async {
    final client = _requireClient();
    final uid = client.auth.currentUser!.id;
    final profileRow = await client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    final contextsRaw = await client.rpc('get_my_role_contexts');
    final contexts = contextsRaw is Map<String, dynamic>
        ? contextsRaw
        : Map<String, dynamic>.from(contextsRaw as Map? ?? const {});

    final rolesRaw = contexts['roles'] as List<dynamic>? ?? const ['customer'];
    final roles = rolesRaw
        .map((item) => AppUserRole.fromDb(item as String?))
        .toSet()
        .toList();
    if (roles.isEmpty) roles.add(AppUserRole.customer);

    final membershipsRaw =
        contexts['business_memberships'] as List<dynamic>? ?? const [];
    final memberships = membershipsRaw
        .whereType<Map>()
        .map((m) => BusinessMembershipSummary.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    final avatarPath = profileRow?['avatar_path'] as String?;
    String? avatarSignedUrl;
    if (avatarPath != null && avatarPath.startsWith('$uid/')) {
      try {
        avatarSignedUrl = await client.storage
            .from(avatarBucket)
            .createSignedUrl(avatarPath, 3600);
      } catch (_) {
        avatarSignedUrl = null;
      }
    }

    final prefsRaw = profileRow?['notification_preferences'];
    final prefsMap = prefsRaw is Map
        ? Map<String, dynamic>.from(prefsRaw)
        : null;

    return ProfileModel(
      id: uid,
      email: (profileRow?['email'] as String?) ??
          (client.auth.currentUser?.email ?? ''),
      firstName: profileRow?['first_name'] as String?,
      lastName: profileRow?['last_name'] as String?,
      phone: profileRow?['phone'] as String?,
      avatarPath: avatarPath,
      avatarSignedUrl: avatarSignedUrl,
      activeRole: AppUserRole.fromDb(
        (contexts['active_role'] ?? profileRow?['active_role']) as String?,
      ),
      activeBusinessId:
          (contexts['active_business_id'] ?? profileRow?['active_business_id'])
              as String?,
      roles: roles,
      businessMemberships: memberships,
      notificationPreferences: NotificationPreferences.fromMap(prefsMap),
    );
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final client = _requireClient();
    final uid = client.auth.currentUser!.id;
    await client.from('profiles').update({
      'first_name': firstName.trim().isEmpty ? null : firstName.trim(),
      'last_name': lastName.trim().isEmpty ? null : lastName.trim(),
      'phone': phone.trim().isEmpty ? null : phone.trim(),
    }).eq('id', uid);
  }

  Future<void> updateNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    final client = _requireClient();
    final uid = client.auth.currentUser!.id;
    await client.from('profiles').update({
      'notification_preferences': preferences.toMap(),
    }).eq('id', uid);
  }

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final client = _requireClient();
    final uid = client.auth.currentUser!.id;
    if (bytes.isEmpty || bytes.length > maxAvatarBytes) {
      throw StateError('Profil fotoğrafı en fazla 5 MB olabilir.');
    }
    final ext = fileExtension.toLowerCase().replaceAll('.', '');
    final contentType = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw StateError('Yalnızca JPG, PNG veya WEBP yüklenebilir.'),
    };
    final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await client.storage.from(avatarBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );
    await client.from('profiles').update({'avatar_path': path}).eq('id', uid);
    return client.storage.from(avatarBucket).createSignedUrl(path, 3600);
  }

  /// Switches active role via `switch_active_role` RPC after verifying
  /// the caller already holds [role] or an active membership in [businessId].
  Future<void> switchActiveRole({
    required AppUserRole role,
    required ProfileModel currentProfile,
    String? businessId,
  }) async {
    final client = _requireClient();
    if (role == AppUserRole.business) {
      final hasActiveBusiness = businessId != null &&
          currentProfile.businessMemberships.any(
            (m) => m.businessId == businessId && m.businessStatus == 'active',
          );
      if (!hasActiveBusiness) {
        throw StateError('Bu işletme için aktif üyeliğiniz bulunmuyor.');
      }
    } else if (!currentProfile.roles.contains(role)) {
      throw StateError('Bu rol hesabınıza tanımlı değil.');
    }

    await client.rpc('switch_active_role', params: {
      'p_role': role.dbValue,
      'p_business_id': role == AppUserRole.business ? businessId : null,
    });
  }

  Future<String> requestPartnerOnboarding({
    required AppUserRole role,
    String note = '',
  }) async {
    final client = _requireClient();
    if (role == AppUserRole.customer) {
      throw StateError('Müşteri rolü zaten varsayılan olarak tanımlıdır.');
    }
    final id = await client.rpc('request_partner_role_onboarding', params: {
      'p_role': role.dbValue,
      'p_business_id': null,
      'p_note': note.trim(),
    });
    return id.toString();
  }

  Future<void> signOut() async {
    await AuthRepository(client: _client).signOut();
  }
}
