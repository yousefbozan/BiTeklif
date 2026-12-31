import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile/data/profile_model.dart';
import '../../profile/data/profile_repository.dart';
import '../data/role_workspace_repository.dart';

class BusinessMemberManagementScreen extends StatefulWidget {
  const BusinessMemberManagementScreen({super.key, required this.businessId});

  final String businessId;

  @override
  State<BusinessMemberManagementScreen> createState() =>
      _BusinessMemberManagementScreenState();
}

class _BusinessMemberManagementScreenState
    extends State<BusinessMemberManagementScreen> {
  final _profiles = ProfileRepository();
  final _workspace = RoleWorkspaceRepository();
  ProfileModel? _profile;
  List<BusinessMemberRecord> _members = const [];
  bool _loading = true;
  bool _authorized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _profiles.fetchProfile();
      final membership = profile.businessMemberships.where(
        (item) => item.businessId == widget.businessId,
      );
      final allowed = membership.any((item) =>
          item.businessStatus == 'active' &&
          (item.memberRole == 'owner' || item.memberRole == 'admin'));
      if (!mounted) return;
      if (!allowed) {
        setState(() {
          _profile = profile;
          _authorized = false;
          _loading = false;
        });
        return;
      }
      final members = await _workspace.listBusinessMembers(widget.businessId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _members = members;
        _authorized = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(error);
        _loading = false;
      });
    }
  }

  Future<void> _act(BusinessMemberRecord member, {required bool remove}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(remove ? 'Üyeyi kaldır' : 'Üyeliği askıya al'),
        content: Text(remove
            ? '${member.email} işletme ekibinden kaldırılsın mı?'
            : '${member.email} üyeliği askıya alınsın mı?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(remove ? 'Kaldır' : 'Askıya al'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (remove) {
        await _workspace.removeBusinessMember(widget.businessId, member.userId);
      } else {
        await _workspace.suspendBusinessMember(
          widget.businessId,
          member.userId,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(remove ? 'Üye kaldırıldı.' : 'Üyelik askıya alındı.')),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(title: const Text('İşletme ekibi')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _StateMessage(
                    title: 'Ekip yüklenemedi',
                    message: _error!,
                    action: 'Tekrar dene',
                    onPressed: _load,
                  )
                : !_authorized
                    ? const _StateMessage(
                        title: 'Yetkisiz erişim',
                        message:
                            'Bu ekip listesini yalnızca işletme sahibi veya yöneticisi görüntüleyebilir.',
                      )
                    : _members.isEmpty
                        ? const _StateMessage(
                            title: 'Ekip üyesi yok',
                            message:
                                'Bu işletme için listelenecek üye bulunmuyor.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _members.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final member = _members[index];
                              final canManage = member.role != 'owner' &&
                                  member.userId != _profile?.id;
                              return Card(
                                child: ListTile(
                                  title: Text(member.email),
                                  subtitle: Text(
                                    '${_roleLabel(member.role)} · ${_statusLabel(member.status)}',
                                  ),
                                  trailing: canManage
                                      ? PopupMenuButton<String>(
                                          tooltip: 'Üye işlemleri',
                                          onSelected: (action) => _act(
                                            member,
                                            remove: action == 'remove',
                                          ),
                                          itemBuilder: (context) => [
                                            if (member.status == 'active')
                                              const PopupMenuItem(
                                                value: 'suspend',
                                                child: Text('Askıya al'),
                                              ),
                                            const PopupMenuItem(
                                              value: 'remove',
                                              child: Text('Ekipten kaldır'),
                                            ),
                                          ],
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
      );

  String _roleLabel(String role) => switch (role) {
        'owner' => 'Sahip',
        'admin' => 'Yönetici',
        'mechanic' => 'Usta',
        _ => 'Personel',
      };

  String _statusLabel(String status) => switch (status) {
        'active' => 'Aktif',
        'suspended' => 'Askıda',
        'invited' => 'Davet edildi',
        _ => 'Bilinmiyor',
      };
}

class PartnerApplicationApprovalScreen extends StatefulWidget {
  const PartnerApplicationApprovalScreen({super.key});

  @override
  State<PartnerApplicationApprovalScreen> createState() =>
      _PartnerApplicationApprovalScreenState();
}

class _PartnerApplicationApprovalScreenState
    extends State<PartnerApplicationApprovalScreen> {
  final _profiles = ProfileRepository();
  final _workspace = RoleWorkspaceRepository();
  List<PartnerRoleApplication> _applications = const [];
  bool _loading = true;
  bool _authorized = false;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _profiles.fetchProfile();
      if (!profile.isPlatformAdmin) {
        if (!mounted) return;
        setState(() {
          _authorized = false;
          _loading = false;
        });
        return;
      }
      final applications = await _workspace.listPendingPartnerApplications();
      if (!mounted) return;
      setState(() {
        _authorized = true;
        _applications = applications;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(error);
        _loading = false;
      });
    }
  }

  Future<void> _decide(
      PartnerRoleApplication application, String decision) async {
    setState(() => _busyId = application.id);
    try {
      await _workspace.decidePartnerApplication(application.id, decision);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(decision == 'approved'
              ? 'Başvuru onaylandı ve rol tanımlandı.'
              : 'Başvuru reddedildi.'),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(title: const Text('Partner başvuruları')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _StateMessage(
                    title: 'Başvurular yüklenemedi',
                    message: _error!,
                    action: 'Tekrar dene',
                    onPressed: _load,
                  )
                : !_authorized
                    ? const _StateMessage(
                        title: 'Yetkisiz erişim',
                        message:
                            'Bu ekran yalnızca platform yöneticilerine açıktır.',
                      )
                    : _applications.isEmpty
                        ? const _StateMessage(
                            title: 'Bekleyen başvuru yok',
                            message:
                                'İncelenecek partner başvurusu bulunmuyor.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _applications.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final application = _applications[index];
                              final busy = _busyId == application.id;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        application.email,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${_roleLabel(application.requestedRole)}${application.businessName == null ? '' : ' · ${application.businessName}'}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      if (application.note.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(application.note),
                                      ],
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          OutlinedButton(
                                            onPressed: busy
                                                ? null
                                                : () => _decide(
                                                      application,
                                                      'rejected',
                                                    ),
                                            child: const Text('Reddet'),
                                          ),
                                          FilledButton(
                                            onPressed: busy
                                                ? null
                                                : () => _decide(
                                                      application,
                                                      'approved',
                                                    ),
                                            child: const Text('Onayla'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
      );

  String _roleLabel(String role) => switch (role) {
        'mechanic' => 'Usta',
        'valet' => 'Vale',
        'business' => 'İşletme',
        'tow_truck' => 'Çekici',
        _ => role,
      };
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (action != null && onPressed != null) ...[
                const SizedBox(height: 12),
                TextButton(onPressed: onPressed, child: Text(action!)),
              ],
            ],
          ),
        ),
      );
}
