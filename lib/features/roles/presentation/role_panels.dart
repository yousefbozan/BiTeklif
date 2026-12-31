import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/form_sheet.dart';
import '../../king_ai/presentation/king_ai_fab.dart';
import '../../mechanics/data/mechanic_model.dart';
import '../../profile/data/profile_model.dart';
import '../../profile/data/profile_repository.dart';
import '../data/role_workspace_repository.dart';
import 'role_workspace_shell.dart';

class RoleWorkspaceScreen extends StatefulWidget {
  const RoleWorkspaceScreen({
    super.key,
    required this.role,
    this.profileRepository,
    this.workspaceRepository,
    this.initialProfile,
    this.initialData,
    this.isOffline = false,
  });

  final AppUserRole role;
  final ProfileRepository? profileRepository;
  final RoleWorkspaceRepository? workspaceRepository;
  final ProfileModel? initialProfile;
  final RoleWorkspaceData? initialData;
  final bool isOffline;

  @override
  State<RoleWorkspaceScreen> createState() => _RoleWorkspaceScreenState();
}

class _RoleWorkspaceScreenState extends State<RoleWorkspaceScreen> {
  late final ProfileRepository _profileRepository;
  late final RoleWorkspaceRepository _workspaceRepository;

  ProfileModel? _profile;
  RoleWorkspaceData? _data;
  bool _loading = true;
  bool _authorized = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _profileRepository = widget.profileRepository ?? ProfileRepository();
    _workspaceRepository =
        widget.workspaceRepository ?? RoleWorkspaceRepository();
    if (widget.initialProfile != null) {
      _profile = widget.initialProfile;
      _authorized = RoleWorkspaceRepository.isRoleAuthorized(
        widget.initialProfile!,
        widget.role,
      );
      _data = widget.initialData ??
          RoleWorkspaceData(
            role: widget.role,
            activeBusiness: widget.initialProfile!.businessMemberships.isEmpty
                ? null
                : widget.initialProfile!.businessMemberships.first,
          );
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.isOffline) {
      setState(() {
        _loading = false;
        _authorized = true;
        _errorMessage = 'Çevrimdışı moddasınız. Bağlantı sağlanınca yenileyin.';
      });
      return;
    }
    if (!_profileRepository.isConfigured ||
        _profileRepository.currentUid == null) {
      setState(() {
        _loading = false;
        _profile = null;
        _authorized = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _profileRepository.fetchProfile();
      final authorized = RoleWorkspaceRepository.isRoleAuthorized(
        profile,
        widget.role,
      );
      if (!authorized) {
        if (!mounted) return;
        setState(() {
          _profile = profile;
          _authorized = false;
          _loading = false;
        });
        return;
      }

      final data = await _workspaceRepository.loadWorkspace(
        profile,
        widget.role,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _authorized = true;
        _data = data;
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

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted && widget.initialProfile == null) await _load();
  }

  Future<void> _editMechanicListing() async {
    try {
      final listing = await _workspaceRepository.fetchMechanicListing();
      if (!mounted) return;
      final saved = await showFormSheet(
        context,
        title: 'Usta profilim',
        description: 'Bu bilgiler usta keşif ekranında herkese görünür.',
        fields: [
          SheetField(
              key: 'name',
              label: 'Görünen ad',
              initial: listing.displayName,
              validate: requiredText),
          SheetField(
              key: 'specializations',
              label: 'Uzmanlıklar (virgülle ayırın)',
              initial: listing.specializations.join(', ')),
          SheetField(
              key: 'price',
              label: 'Başlangıç ücreti (₺)',
              initial: listing.startingPrice == null
                  ? ''
                  : formatPrice(listing.startingPrice!).replaceAll(' ₺', ''),
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              validate: (value) =>
                  value.trim().isNotEmpty && parsePrice(value) == null
                      ? 'Geçerli bir tutar girin.'
                      : null),
          SheetField(
              key: 'bio',
              label: 'Hakkında',
              initial: listing.bio ?? '',
              maxLines: 4,
              maxLength: 1000),
        ],
        submitLabel: 'Kaydet',
        onSubmit: (values) =>
            _workspaceRepository.saveMechanicListing(MechanicListing(
          displayName: values['name']!,
          bio: values['bio'],
          specializations: values['specializations']!.split(','),
          startingPrice: parsePrice(values['price']!),
        )),
      );
      if (saved && mounted) {
        showMessage(context, 'Usta profiliniz güncellendi.');
      }
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _editBusinessListing(String businessId) async {
    try {
      final listing =
          await _workspaceRepository.fetchBusinessListing(businessId);
      if (!mounted) return;
      final saved = await showFormSheet(
        context,
        title: 'Adres ve çalışma saatleri',
        description: 'Kapalı günleri boş bırakın.',
        fields: [
          SheetField(
              key: 'address',
              label: 'Adres',
              initial: listing.address ?? '',
              maxLines: 2),
          for (final day in MechanicModel.weekDays.entries)
            SheetField(
                key: day.key,
                label: day.value,
                hint: '09:00-18:00',
                initial: listing.workingHours[day.key] ?? '',
                keyboard: TextInputType.datetime,
                validate: BusinessListing.validateHours),
        ],
        submitLabel: 'Kaydet',
        onSubmit: (values) => _workspaceRepository.saveBusinessListing(
          businessId,
          BusinessListing(
            address: values['address'],
            workingHours: {
              for (final day in MechanicModel.weekDays.keys) day: values[day]!
            },
          ),
        ),
      );
      if (saved && mounted) {
        showMessage(context, 'İşletme bilgileri güncellendi.');
      }
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  String get _title => switch (widget.role) {
        AppUserRole.customer => 'Müşteri Paneli',
        AppUserRole.mechanic => 'Usta Paneli',
        AppUserRole.valet => 'Vale Paneli',
        AppUserRole.business => 'İşletme Paneli',
        AppUserRole.towTruck => 'Çekici Paneli',
      };

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return RoleWorkspaceShell(
      title: _title,
      role: widget.role,
      loading: _loading,
      authorized: _authorized,
      errorMessage: _errorMessage,
      profile: _profile,
      onRetry: _load,
      body: data == null
          ? const SizedBox.shrink()
          : _buildRoleBody(context, data),
    );
  }

  Widget _buildRoleBody(BuildContext context, RoleWorkspaceData data) {
    return ListView(
      padding:
          const EdgeInsets.fromLTRB(20, 8, 20, KingAiFab.listBottomPadding),
      children: [
        ..._buildHeaderCards(context, data),
        const SizedBox(height: 16),
        ..._buildRoleActions(context, data),
        const SizedBox(height: 16),
        const Text(
          'Güncel Kayıtlar',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        if (data.items.isEmpty)
          const RoleEmptyListCard(
            message: 'Bu rol için henüz aktif kayıt bulunmuyor.',
          )
        else
          for (final item in data.items) ...[
            RoleActionRow(
              icon: Icons.assignment_outlined,
              title: item.title,
              subtitle: item.subtitle,
              badge: item.statusLabel,
              onTap: item.route == null ? null : () => _open(item.route!),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  List<Widget> _buildHeaderCards(BuildContext context, RoleWorkspaceData data) {
    return switch (data.role) {
      AppUserRole.customer => [
          RoleMetricCard(
            label: 'Kayıtlı Araç',
            value: '${data.primaryCount}',
            icon: Icons.directions_car_outlined,
          ),
          const SizedBox(height: 10),
          RoleMetricCard(
            label: 'Servis Talepleri',
            value: '${data.secondaryCount}',
            icon: Icons.receipt_long_outlined,
          ),
        ],
      AppUserRole.mechanic => [
          RoleMetricCard(
            label: 'Aktif Servis İşleri',
            value: '${data.primaryCount}',
            icon: Icons.build_outlined,
          ),
        ],
      AppUserRole.valet => [
          RoleMetricCard(
            label: 'Aktif Vale Görevleri',
            value: '${data.primaryCount}',
            icon: Icons.local_taxi_outlined,
          ),
          const SizedBox(height: 10),
          RoleMetricCard(
            label: 'Açık Vale Talepleri',
            value: '${data.secondaryCount}',
            icon: Icons.pending_actions_outlined,
          ),
        ],
      AppUserRole.business => [
          RoleMetricCard(
            label: data.activeBusiness != null
                ? '${data.activeBusiness!.businessName} (${data.activeBusiness!.memberRoleLabel})'
                : 'Aktif İşletme',
            value: '${data.primaryCount} aktif iş emri',
            icon: Icons.storefront_outlined,
          ),
        ],
      AppUserRole.towTruck => [
          RoleMetricCard(
            label: 'Aktif Çekici İşleri',
            value: '${data.primaryCount}',
            icon: Icons.local_shipping_outlined,
          ),
          const SizedBox(height: 10),
          RoleMetricCard(
            label: 'Açık Çekici Talepleri',
            value: '${data.secondaryCount}',
            icon: Icons.pending_actions_outlined,
          ),
        ],
    };
  }

  List<Widget> _buildRoleActions(BuildContext context, RoleWorkspaceData data) {
    return switch (data.role) {
      AppUserRole.customer => [
          RoleActionRow(
            icon: Icons.directions_car_outlined,
            title: 'Garajım ve Araçlarım',
            subtitle: 'Kayıtlı araçları ve bakım pasaportunu yönet',
            onTap: () => context.push('/screen/26'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.search_rounded,
            title: 'Usta ve Servis Keşfet',
            subtitle: 'Servisleri, puanları ve favorileri incele',
            onTap: () => context.push('/screen/07'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.add_circle_outline_rounded,
            title: 'Servis Talebi Oluştur',
            subtitle: 'Aracın için ustalardan teklif iste',
            onTap: () => context.push('/screen/09'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.receipt_long_outlined,
            title: 'Taleplerim ve Teklifler',
            subtitle: 'Gelen teklifleri karşılaştır ve kabul et',
            onTap: () => context.push('/screen/21'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.track_changes_outlined,
            title: 'İş Takibi ve Teslimat',
            subtitle: 'Onaylı servis aşamaları ve teslimat doğrulama',
            onTap: () => context.push('/service-tracking'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.local_taxi_outlined,
            title: 'Vale Rezervasyonları',
            subtitle: 'Vale talebi oluştur ve teslim kayıtlarını onayla',
            onTap: () => context.push('/screen/54'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.local_shipping_outlined,
            title: 'Çekici Hizmeti',
            subtitle: 'Çekici çağır, teklifleri karşılaştır',
            onTap: () => context.push('/screen/14'),
          ),
        ],
      AppUserRole.mechanic => [
          for (final business in _profile?.businessMemberships ??
              const <BusinessMembershipSummary>[])
            if (business.businessStatus == 'active' &&
                business.memberRole == 'mechanic') ...[
              RoleActionRow(
                icon: Icons.inbox_outlined,
                title: 'Gelen Talepler',
                subtitle: '${business.businessName} için talepler ve teklifler',
                onTap: () => _open(
                    '/workspace/requests?business=${business.businessId}'),
              ),
              const SizedBox(height: 8),
            ],
          RoleActionRow(
            icon: Icons.track_changes_outlined,
            title: 'Servis İş Takibi',
            subtitle: 'İş emirlerini görüntüle ve aşamalarını ilerlet',
            onTap: () => _open('/service-tracking'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.badge_outlined,
            title: 'Usta Profilim',
            subtitle: 'Uzmanlık, başlangıç ücreti ve tanıtım bilgileri',
            onTap: _editMechanicListing,
          ),
        ],
      AppUserRole.valet => [
          RoleActionRow(
            icon: Icons.key_outlined,
            title: 'Vale Görevleri',
            subtitle: 'Görev al, aracı teslim al ve geri teslim et',
            onTap: () => _open('/workspace/valet/tasks'),
          ),
        ],
      AppUserRole.business => [
          if (data.activeBusiness case final business?) ...[
            if (business.memberRole != 'staff') ...[
              RoleActionRow(
                icon: Icons.inbox_outlined,
                title: 'Gelen Talepler',
                subtitle: 'Müşteri taleplerini incele ve teklif ver',
                onTap: () => _open(
                    '/workspace/requests?business=${business.businessId}'),
              ),
              const SizedBox(height: 8),
            ],
            RoleActionRow(
              icon: Icons.track_changes_outlined,
              title: 'İşletme İş Emirleri',
              subtitle: 'Servis işlerini görüntüle ve ilerlet',
              onTap: () =>
                  _open('/service-tracking?business=${business.businessId}'),
            ),
            if (business.memberRole == 'owner' ||
                business.memberRole == 'admin') ...[
              RoleActionRow(
                icon: Icons.groups_outlined,
                title: 'İşletme ekibini yönet',
                subtitle: 'Üyeleri görüntüle, askıya al veya kaldır',
                onTap: () => _open(
                  '/workspace/business/members?business=${business.businessId}',
                ),
              ),
              const SizedBox(height: 8),
              RoleActionRow(
                icon: Icons.schedule_outlined,
                title: 'Adres ve Çalışma Saatleri',
                subtitle: 'Müşterilerin gördüğü işletme bilgileri',
                onTap: () => _editBusinessListing(business.businessId),
              ),
            ],
          ],
        ],
      AppUserRole.towTruck => [
          RoleActionRow(
            icon: Icons.local_shipping_outlined,
            title: 'Çekici İşleri',
            subtitle: 'Açık taleplere teklif ver, kabul edilen işleri ilerlet',
            onTap: () => _open('/workspace/tow-truck/tasks'),
          ),
        ],
    };
  }
}
