import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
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
  });

  final AppUserRole role;
  final ProfileRepository? profileRepository;
  final RoleWorkspaceRepository? workspaceRepository;
  final ProfileModel? initialProfile;
  final RoleWorkspaceData? initialData;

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
        _errorMessage = error is StateError
            ? error.message
            : 'Panel verileri şu anda yüklenemedi.';
      });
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
      body: data == null ? const SizedBox.shrink() : _buildRoleBody(context, data),
    );
  }

  Widget _buildRoleBody(BuildContext context, RoleWorkspaceData data) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        ..._buildHeaderCards(context, data),
        const SizedBox(height: 16),
        ..._buildPendingNotices(data.role),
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
              disabledBadge: item.statusLabel,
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
            label: 'Son Servis Talepleri',
            value: '${data.secondaryCount}',
            icon: Icons.receipt_long_outlined,
          ),
        ],
      AppUserRole.mechanic => [
          RoleMetricCard(
            label: 'Atanan Servis İşleri',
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
        ],
      AppUserRole.business => [
          RoleMetricCard(
            label: data.activeBusiness != null
                ? '${data.activeBusiness!.businessName} (${data.activeBusiness!.memberRole})'
                : 'Aktif İşletme',
            value: '${data.primaryCount} İş Emri',
            icon: Icons.storefront_outlined,
          ),
        ],
      AppUserRole.towTruck => [
          RoleMetricCard(
            label: 'Çekici Talepleri',
            value: '${data.primaryCount}',
            icon: Icons.local_shipping_outlined,
          ),
        ],
    };
  }

  List<Widget> _buildPendingNotices(AppUserRole role) {
    if (role == AppUserRole.customer || role == AppUserRole.mechanic) {
      return const [
        PendingRpcNoticeCard(
          title: 'Teklif Reddetme (reject_service_quote)',
          description:
              'Sunucu tarafında reject_service_quote RPC\'si tamamlanana kadar teklif reddetme kapalıdır.',
        ),
      ];
    }
    if (role == AppUserRole.valet) {
      return const [
        PendingRpcNoticeCard(
          title: 'Teslim / İade Onayı (confirm_pickup / confirm_return)',
          description:
              'Vale teslim alma ve geri teslim onay RPC\'leri tanımlanana kadar bu işlemler beklemededir.',
        ),
      ];
    }
    return const [];
  }

  List<Widget> _buildRoleActions(BuildContext context, RoleWorkspaceData data) {
    return switch (data.role) {
      AppUserRole.customer => [
          RoleActionRow(
            icon: Icons.home_outlined,
            title: 'Müşteri Ana Sayfası',
            subtitle: 'Araçlar ve servis kısayollarına dön',
            onTap: () => context.go('/'),
          ),
          const SizedBox(height: 8),
          const RoleActionRow(
            icon: Icons.cancel_outlined,
            title: 'Teklifi Reddet',
            subtitle: 'reject_service_quote RPC bağlantısı',
            disabledBadge: 'Beklemede',
          ),
        ],
      AppUserRole.mechanic => [
          RoleActionRow(
            icon: Icons.track_changes_outlined,
            title: 'Servis İş Takibi',
            subtitle: 'Onaylı iş emirlerini advance_service_job ile ilerlet',
            onTap: () => context.push('/service-tracking'),
          ),
        ],
      AppUserRole.valet => [
          const RoleActionRow(
            icon: Icons.key_outlined,
            title: 'Araç Teslim Al (confirm_pickup)',
            subtitle: 'Kilometre ve anahtar devir onayı',
            disabledBadge: 'Beklemede',
          ),
          const SizedBox(height: 8),
          const RoleActionRow(
            icon: Icons.assignment_turned_in_outlined,
            title: 'Aracı Geri Teslim Et (confirm_return)',
            subtitle: 'Müşteri geri teslim onayı',
            disabledBadge: 'Beklemede',
          ),
        ],
      AppUserRole.business => [
          RoleActionRow(
            icon: Icons.track_changes_outlined,
            title: 'İşletme İş Emirleri',
            subtitle: 'Aktif servis işlerini görüntüle',
            onTap: () => context.push('/service-tracking'),
          ),
          const SizedBox(height: 8),
          RoleActionRow(
            icon: Icons.group_outlined,
            title: 'Ekip ve Davet Yönetimi',
            subtitle: data.activeBusiness?.memberRole == 'owner' ||
                    data.activeBusiness?.memberRole == 'admin'
                ? 'Yetkili yönetici erişimi aktif'
                : 'Personel (salt-okunur) erişim',
            onTap: () => context.go('/screen/32'),
          ),
        ],
      AppUserRole.towTruck => [
          RoleActionRow(
            icon: Icons.local_shipping_outlined,
            title: 'Çekici Talepleri',
            subtitle: 'Aktif çekici isteklerini incele',
            onTap: () => context.push('/screen/14'),
          ),
        ],
    };
  }
}
