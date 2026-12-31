enum AppUserRole {
  customer('customer', 'Müşteri'),
  mechanic('mechanic', 'Usta'),
  valet('valet', 'Vale'),
  business('business', 'İşletme'),
  towTruck('tow_truck', 'Çekici');

  const AppUserRole(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static AppUserRole fromDb(String? value) {
    return AppUserRole.values.firstWhere(
      (role) => role.dbValue == value,
      orElse: () => AppUserRole.customer,
    );
  }
}

class BusinessMembershipSummary {
  const BusinessMembershipSummary({
    required this.businessId,
    required this.businessName,
    required this.businessStatus,
    required this.memberRole,
  });

  final String businessId;
  final String businessName;
  final String businessStatus;
  final String memberRole;

  String get memberRoleLabel => switch (memberRole) {
        'owner' => 'Sahip',
        'admin' => 'Yönetici',
        'mechanic' => 'Usta',
        _ => 'Personel',
      };

  factory BusinessMembershipSummary.fromMap(Map<String, dynamic> map) {
    return BusinessMembershipSummary(
      businessId: map['business_id'] as String? ?? '',
      businessName: map['business_name'] as String? ?? 'İşletme',
      businessStatus: map['business_status'] as String? ?? 'pending',
      memberRole: map['member_role'] as String? ?? 'staff',
    );
  }
}

class NotificationPreferences {
  const NotificationPreferences({
    this.serviceUpdates = true,
    this.quoteOffers = true,
    this.maintenanceReminders = true,
    this.marketing = false,
  });

  final bool serviceUpdates;
  final bool quoteOffers;
  final bool maintenanceReminders;
  final bool marketing;

  factory NotificationPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const NotificationPreferences();
    return NotificationPreferences(
      serviceUpdates: map['service_updates'] as bool? ?? true,
      quoteOffers: map['quote_offers'] as bool? ?? true,
      maintenanceReminders: map['maintenance_reminders'] as bool? ?? true,
      marketing: map['marketing'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'service_updates': serviceUpdates,
        'quote_offers': quoteOffers,
        'maintenance_reminders': maintenanceReminders,
        'marketing': marketing,
      };

  NotificationPreferences copyWith({
    bool? serviceUpdates,
    bool? quoteOffers,
    bool? maintenanceReminders,
    bool? marketing,
  }) {
    return NotificationPreferences(
      serviceUpdates: serviceUpdates ?? this.serviceUpdates,
      quoteOffers: quoteOffers ?? this.quoteOffers,
      maintenanceReminders: maintenanceReminders ?? this.maintenanceReminders,
      marketing: marketing ?? this.marketing,
    );
  }
}

class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.avatarPath,
    this.avatarSignedUrl,
    this.activeRole = AppUserRole.customer,
    this.activeBusinessId,
    this.roles = const [AppUserRole.customer],
    this.isPlatformAdmin = false,
    this.businessMemberships = const [],
    this.notificationPreferences = const NotificationPreferences(),
  });

  final String id;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? avatarPath;
  final String? avatarSignedUrl;
  final AppUserRole activeRole;
  final String? activeBusinessId;
  final List<AppUserRole> roles;
  final bool isPlatformAdmin;
  final List<BusinessMembershipSummary> businessMemberships;
  final NotificationPreferences notificationPreferences;

  String get fullName {
    final parts = [firstName, lastName]
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) return parts.join(' ');
    if (email.trim().isNotEmpty) return email.split('@').first;
    return 'SanAİ360 Kullanıcısı';
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'S';
  }

  ProfileModel copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? avatarPath,
    String? avatarSignedUrl,
    AppUserRole? activeRole,
    String? activeBusinessId,
    List<AppUserRole>? roles,
    bool? isPlatformAdmin,
    List<BusinessMembershipSummary>? businessMemberships,
    NotificationPreferences? notificationPreferences,
  }) {
    return ProfileModel(
      id: id,
      email: email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarSignedUrl: avatarSignedUrl ?? this.avatarSignedUrl,
      activeRole: activeRole ?? this.activeRole,
      activeBusinessId: activeBusinessId ?? this.activeBusinessId,
      roles: roles ?? this.roles,
      isPlatformAdmin: isPlatformAdmin ?? this.isPlatformAdmin,
      businessMemberships: businessMemberships ?? this.businessMemberships,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
    );
  }
}
