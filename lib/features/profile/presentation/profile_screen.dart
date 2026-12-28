import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/config/legal_document_urls.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_input.dart';
import '../../../core/widgets/form_sheet.dart';
import '../../king_ai/presentation/king_ai_fab.dart';
import '../../roles/data/role_workspace_repository.dart';
import '../data/profile_model.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.repository,
    this.initialProfile,
    this.isOffline = false,
  });

  final ProfileRepository? repository;
  final ProfileModel? initialProfile;
  final bool isOffline;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileRepository _repository;
  ProfileModel? _profile;
  bool _loading = true;
  bool _busy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ProfileRepository();
    if (widget.initialProfile != null) {
      _profile = widget.initialProfile;
      _loading = false;
    } else {
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    if (widget.isOffline) {
      setState(() {
        _loading = false;
        _errorMessage = 'Çevrimdışı moddasınız. Bağlantı sağlanınca yenileyin.';
      });
      return;
    }
    if (!_repository.isConfigured || _repository.currentUid == null) {
      setState(() {
        _loading = false;
        _profile = null;
        _errorMessage = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final loaded = await _repository.fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = friendlyError(error);
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    setState(() => _busy = true);
    try {
      final image = await pickImage(maxBytes: ProfileRepository.maxAvatarBytes);
      if (image == null) return;
      final signedUrl = await _repository.uploadAvatar(
        bytes: image.bytes,
        fileExtension: image.extension,
      );
      if (!mounted) return;
      setState(() {
        _profile = _profile?.copyWith(avatarSignedUrl: signedUrl);
      });
      _showSnack('Profil fotoğrafı güncellendi.');
    } catch (error) {
      _showSnack(friendlyError(error, fallback: 'Fotoğraf yüklenemedi.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openEditProfileSheet(ProfileModel profile) async {
    final saved = await showFormSheet(
      context,
      title: 'Profili Düzenle',
      fields: [
        SheetField(key: 'first', label: 'Ad', initial: profile.firstName ?? ''),
        SheetField(
            key: 'last', label: 'Soyad', initial: profile.lastName ?? ''),
        SheetField(
          key: 'phone',
          label: 'Telefon',
          initial: profile.phone ?? '',
          keyboard: TextInputType.phone,
          validate: (value) {
            final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
            return value.trim().isNotEmpty && digits.length < 10
                ? 'Geçerli bir telefon numarası girin.'
                : null;
          },
        ),
      ],
      submitLabel: 'Kaydet',
      onSubmit: (values) => _repository.updateProfile(
        firstName: values['first']!,
        lastName: values['last']!,
        phone: values['phone']!,
      ),
    );
    if (!saved || !mounted) return;
    _showSnack('Profil bilgileri kaydedildi.');
    await _loadProfile();
  }

  Future<void> _switchRole(
    ProfileModel profile,
    AppUserRole role, {
    String? businessId,
  }) async {
    setState(() => _busy = true);
    try {
      await _repository.switchActiveRole(
        role: role,
        currentProfile: profile,
        businessId: businessId,
      );
      if (!mounted) return;
      // Read back what the server stored, including a cleared business.
      await _loadProfile();
      _showSnack('Aktif rol "${role.label}" olarak değiştirildi.');
    } catch (error) {
      _showSnack(
        friendlyError(error, fallback: 'Rol değiştirilemedi.'),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openOnboardingSheet() async {
    var selectedRole = AppUserRole.mechanic;
    final noteController = TextEditingController();
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Partner Rolü Başvurusu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Partner rolleri doğrulama sonrasında platform yöneticisi tarafından onaylanır.',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<AppUserRole>(
                    value: selectedRole,
                    items: const [
                      AppUserRole.mechanic,
                      AppUserRole.valet,
                      AppUserRole.business,
                      AppUserRole.towTruck,
                    ]
                        .map(
                          (role) => DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedRole = value);
                      }
                    },
                    decoration:
                        const InputDecoration(labelText: 'Başvurulan Rol'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'İşletme / Yetki Notu (opsiyonel)',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: const Text('Başvuru Gönder'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (submitted != true) return;
    setState(() => _busy = true);
    try {
      await _repository.requestPartnerOnboarding(
        role: selectedRole,
        note: noteController.text,
      );
      _showSnack('${selectedRole.label} rolü için başvurunuz alındı.');
    } catch (error) {
      _showSnack(friendlyError(error, fallback: 'Başvuru gönderilemedi.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateNotifications(
    ProfileModel profile,
    NotificationPreferences updated,
  ) async {
    setState(() {
      _profile = profile.copyWith(notificationPreferences: updated);
    });
    try {
      await _repository.updateNotificationPreferences(updated);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _profile = profile;
      });
      _showSnack(
        friendlyError(error, fallback: 'Bildirim tercihleri kaydedilemedi.'),
      );
    }
  }

  void _openAgreementSheet(String title, _AgreementDocument document) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              document.placeholderText,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            if (document.url != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                document.url!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await _repository.signOut();
      if (!mounted) return;
      context.go('/auth/login');
    } catch (error) {
      _showSnack(friendlyError(error, fallback: 'Çıkış yapılamadı.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text(
          'Profilim',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (_profile != null)
            IconButton(
              tooltip: 'Yenile',
              onPressed: _busy ? null : _loadProfile,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: const KingAiFab(),
      bottomNavigationBar: _ProfileBottomBar(
        onHome: () => context.go('/'),
        onDiscover: () => context.go('/screen/07'),
        onGarage: () => context.go('/screen/26'),
        onRequests: () => context.go('/screen/21'),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _profile == null) {
      return _ProfileStateView(
        icon: widget.isOffline
            ? Icons.wifi_off_rounded
            : Icons.error_outline_rounded,
        title: widget.isOffline ? 'Bağlantı yok' : 'Profil yüklenemedi',
        description: _errorMessage!,
        actionLabel: 'Tekrar Dene',
        onAction: _loadProfile,
      );
    }

    final profile = _profile;
    if (profile == null) {
      return _ProfileStateView(
        icon: Icons.person_outline_rounded,
        title: 'Oturum açılmadı',
        description:
            'Profilinizi, araç kısayollarınızı ve rol tercihlerinizi yönetmek için giriş yapın.',
        actionLabel: 'Giriş Yap',
        onAction: () => context.go('/auth/login'),
      );
    }

    return Stack(
      children: [
        ListView(
          padding:
              const EdgeInsets.fromLTRB(20, 8, 20, KingAiFab.listBottomPadding),
          children: [
            if (widget.isOffline)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
                child: const Text(
                  'Çevrimdışı mod: Değişiklikler bağlantı sağlanana kadar kaydedilemez.',
                  style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                ),
              ),
            _ProfileHeaderCard(
              profile: profile,
              onEditTap: _busy ? null : () => _openEditProfileSheet(profile),
              onAvatarTap: _busy ? null : _pickAndUploadAvatar,
            ),
            const SizedBox(height: 16),
            _RoleContextCard(
              profile: profile,
              busy: _busy,
              onSwitchRole: (role, {businessId}) =>
                  _switchRole(profile, role, businessId: businessId),
              onOpenPanel: () => context.push(
                RoleWorkspaceRepository.routeForRole(profile.activeRole),
              ),
              onRequestOnboarding: _openOnboardingSheet,
            ),
            const SizedBox(height: 16),
            const _SectionTitle('Garaj ve Hizmetler'),
            const SizedBox(height: 8),
            _MenuGroupCard(
              items: [
                _MenuRowData(
                  icon: Icons.directions_car_outlined,
                  title: 'Garajım',
                  subtitle: 'Kayıtlı araçları görüntüle ve yönet',
                  onTap: () => context.push('/screen/26'),
                ),
                _MenuRowData(
                  icon: Icons.build_outlined,
                  title: 'Bakım Geçmişi',
                  subtitle: 'Servis ve periyodik bakım kayıtları',
                  onTap: () => context.push('/screen/28'),
                ),
                _MenuRowData(
                  icon: Icons.favorite_border_rounded,
                  title: 'Kayıtlı Ustalar',
                  subtitle: 'Favori servis ve ustalarınız',
                  onTap: () => context.push('/screen/61'),
                ),
                _MenuRowData(
                  icon: Icons.local_taxi_outlined,
                  title: 'Vale Rezervasyonları',
                  subtitle: 'Aktif ve geçmiş vale talepleri',
                  onTap: () => context.push('/screen/54'),
                ),
                _MenuRowData(
                  icon: Icons.local_shipping_outlined,
                  title: 'Çekici Talepleri',
                  subtitle: 'Çekici talepleri ve teklifleri',
                  onTap: () => context.push('/screen/14'),
                ),
                _MenuRowData(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Mesajlar',
                  subtitle: 'Servislerle yazışmalarınız',
                  onTap: () => context.push('/screen/38'),
                ),
                _MenuRowData(
                  icon: Icons.notifications_none_rounded,
                  title: 'Bildirimler',
                  subtitle: 'Teklif, servis ve mesaj gelişmeleri',
                  onTap: () => context.push('/screen/39'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionTitle('Bildirim Tercihleri'),
            const SizedBox(height: 8),
            _NotificationPreferencesCard(
              preferences: profile.notificationPreferences,
              onChanged: (updated) => _updateNotifications(profile, updated),
            ),
            const SizedBox(height: 16),
            const _SectionTitle('Sözleşmeler ve Oturum'),
            const SizedBox(height: 8),
            _MenuGroupCard(
              items: [
                _MenuRowData(
                  icon: Icons.description_outlined,
                  title: 'Kullanım Koşulları',
                  onTap: () => _openAgreementSheet(
                    'Kullanım Koşulları',
                    _AgreementDocument(
                      placeholderText:
                          'Onayli hukuki metin ve baglanti eklendiginde bu bolum guncellenecek.',
                      url: LegalDocumentUrls.optional(
                        LegalDocumentUrls.termsOfUse,
                      ),
                    ),
                  ),
                ),
                _MenuRowData(
                  icon: Icons.privacy_tip_outlined,
                  title: 'KVKK Aydınlatma Metni',
                  onTap: () => _openAgreementSheet(
                    'KVKK Aydınlatma Metni',
                    _AgreementDocument(
                      placeholderText:
                          'Onayli hukuki metin ve baglanti eklendiginde bu bolum guncellenecek.',
                      url: LegalDocumentUrls.optional(
                        LegalDocumentUrls.kvkkNotice,
                      ),
                    ),
                  ),
                ),
                _MenuRowData(
                  icon: Icons.policy_outlined,
                  title: 'Gizlilik Politikası',
                  onTap: () => _openAgreementSheet(
                    'Gizlilik Politikası',
                    _AgreementDocument(
                      placeholderText:
                          'Onayli gizlilik metni ve baglantisi eklendiginde bu bolum guncellenecek.',
                      url: LegalDocumentUrls.optional(
                        LegalDocumentUrls.privacyPolicy,
                      ),
                    ),
                  ),
                ),
                _MenuRowData(
                  icon: Icons.logout_rounded,
                  title: 'Çıkış Yap',
                  destructive: true,
                  onTap: _busy ? () {} : _signOut,
                ),
              ],
            ),
          ],
        ),
        if (_busy)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}

class _AgreementDocument {
  _AgreementDocument({required this.placeholderText, this.url});

  final String placeholderText;
  final String? url;
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.profile,
    required this.onEditTap,
    required this.onAvatarTap,
  });

  final ProfileModel profile;
  final VoidCallback? onEditTap;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final signedUrl = profile.avatarSignedUrl;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onAvatarTap,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFE8EDFA),
                  backgroundImage:
                      signedUrl != null ? NetworkImage(signedUrl) : null,
                  child: signedUrl == null
                      ? Text(
                          profile.initials,
                          style: const TextStyle(
                            color: AppColors.blue,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.navy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (profile.phone != null && profile.phone!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    profile.phone!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Düzenle',
            onPressed: onEditTap,
            icon: const Icon(Icons.edit_outlined, color: AppColors.blue),
          ),
        ],
      ),
    );
  }
}

class _RoleContextCard extends StatelessWidget {
  const _RoleContextCard({
    required this.profile,
    required this.busy,
    required this.onSwitchRole,
    required this.onOpenPanel,
    required this.onRequestOnboarding,
  });

  final ProfileModel profile;
  final bool busy;
  final void Function(AppUserRole role, {String? businessId}) onSwitchRole;
  final VoidCallback onOpenPanel;
  final VoidCallback onRequestOnboarding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Aktif Rol',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EDFA),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  profile.activeRole.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final role in profile.roles)
                ChoiceChip(
                  label: Text(role.label),
                  selected: profile.activeRole == role &&
                      profile.activeBusinessId == null,
                  onSelected: busy ? null : (_) => onSwitchRole(role),
                ),
              for (final membership in profile.businessMemberships)
                ChoiceChip(
                  label: Text(
                      '${membership.businessName} (${membership.memberRoleLabel})'),
                  selected: profile.activeRole == AppUserRole.business &&
                      profile.activeBusinessId == membership.businessId,
                  onSelected: busy || membership.businessStatus != 'active'
                      ? null
                      : (_) => onSwitchRole(
                            AppUserRole.business,
                            businessId: membership.businessId,
                          ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: busy ? null : onOpenPanel,
                icon: const Icon(Icons.dashboard_outlined, size: 18),
                label: const Text('Rol Panelini Aç'),
              ),
              TextButton.icon(
                onPressed: busy ? null : onRequestOnboarding,
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: const Text('Partner Rolü Başvurusu Yap'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationPreferencesCard extends StatelessWidget {
  const _NotificationPreferencesCard({
    required this.preferences,
    required this.onChanged,
  });

  final NotificationPreferences preferences;
  final ValueChanged<NotificationPreferences> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Servis Güncellemeleri'),
            subtitle: const Text('İş emri ve teslimat bildirimleri'),
            value: preferences.serviceUpdates,
            onChanged: (v) =>
                onChanged(preferences.copyWith(serviceUpdates: v)),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Teklif Bildirimleri'),
            subtitle: const Text('Yeni usta teklifleri geldiğinde uyar'),
            value: preferences.quoteOffers,
            onChanged: (v) => onChanged(preferences.copyWith(quoteOffers: v)),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Bakım Hatırlatmaları'),
            subtitle: const Text('Muayene, sigorta ve bakım tarihleri'),
            value: preferences.maintenanceReminders,
            onChanged: (v) =>
                onChanged(preferences.copyWith(maintenanceReminders: v)),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Kampanya ve Duyurular'),
            value: preferences.marketing,
            onChanged: (v) => onChanged(preferences.copyWith(marketing: v)),
          ),
        ],
      ),
    );
  }
}

class _MenuRowData {
  const _MenuRowData({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;
}

class _MenuGroupCard extends StatelessWidget {
  const _MenuGroupCard({required this.items});

  final List<_MenuRowData> items;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              leading: Icon(
                items[i].icon,
                color: items[i].destructive
                    ? const Color(0xFFDC2626)
                    : AppColors.navy,
              ),
              title: Text(
                items[i].title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: items[i].destructive
                      ? const Color(0xFFDC2626)
                      : AppColors.textPrimary,
                ),
              ),
              subtitle:
                  items[i].subtitle != null ? Text(items[i].subtitle!) : null,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: items[i].onTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _ProfileStateView extends StatelessWidget {
  const _ProfileStateView({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.blue),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBottomBar extends StatelessWidget {
  const _ProfileBottomBar({
    required this.onHome,
    required this.onDiscover,
    required this.onGarage,
    required this.onRequests,
  });

  final VoidCallback onHome;
  final VoidCallback onDiscover;
  final VoidCallback onGarage;
  final VoidCallback onRequests;

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 4,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: AppColors.textSecondary,
      onTap: (index) {
        switch (index) {
          case 0:
            onHome();
          case 1:
            onDiscover();
          case 2:
            onGarage();
          case 3:
            onRequests();
          case 4:
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          label: 'Ana Sayfa',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.search_rounded),
          label: 'Keşfet',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.directions_car_outlined),
          label: 'Garajım',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long_outlined),
          label: 'Taleplerim',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_rounded),
          label: 'Profil',
        ),
      ],
    );
  }
}
