import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/image_input.dart';
import '../../../core/widgets/app_state_view.dart';
import '../data/vehicle_document_repository.dart';

class VehicleDocumentsScreen extends StatefulWidget {
  const VehicleDocumentsScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  State<VehicleDocumentsScreen> createState() => _VehicleDocumentsScreenState();
}

class _VehicleDocumentsScreenState extends State<VehicleDocumentsScreen> {
  final _repository = VehicleDocumentRepository();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload(Future<void> Function() reload) async {
    final type = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in vehicleDocumentTypes.entries)
              ListTile(
                title: Text(item.value),
                onTap: () => Navigator.pop(sheetContext, item.key),
              ),
          ],
        ),
      ),
    );
    if (type == null || !mounted) return;
    await _run(() async {
      final image = await pickImage();
      if (image == null) return;
      await _repository.upload(
          vehicleId: widget.vehicleId, type: type, image: image);
      if (mounted) showMessage(context, 'Belge yüklendi.');
      await reload();
    });
  }

  Future<void> _delete(
      VehicleDocument document, Future<void> Function() reload) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Belge silinsin mi?'),
        content: Text('${document.typeLabel} kalıcı olarak silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await _repository.delete(document);
      await reload();
    });
  }

  void _open(VehicleDocument document) {
    final url = document.signedUrl;
    if (url == null || !document.isImage) {
      showMessage(context, 'Bu belge uygulama içinde görüntülenemiyor.');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(
            url,
            errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24), child: Text('Belge açılamadı.')),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/26'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Belgeler ve fotoğraflar',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        builder: (_) => AsyncLoader<List<VehicleDocument>>(
          load: () => _repository.fetchDocuments(widget.vehicleId),
          builder: (context, documents, reload) {
            if (documents.isEmpty) {
              return AppStateView(
                icon: Icons.folder_open_outlined,
                title: 'Belge veya fotoğraf yok',
                description:
                    'Ruhsat, sigorta ve servis fişlerinizin fotoğrafını özel alanınızda saklayın.',
                actionLabel: _busy ? 'Yükleniyor…' : 'Belge ekle',
                onAction: _busy ? () {} : () => _upload(reload),
              );
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (_busy) const LinearProgressIndicator(),
                for (final item in documents)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      onTap: () => _open(item),
                      leading: Icon(
                          item.isImage
                              ? Icons.image_outlined
                              : Icons.picture_as_pdf_outlined,
                          color: AppColors.blue),
                      title: Text(item.typeLabel,
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text([
                        if (item.createdAt != null)
                          formatDate(item.createdAt!),
                        if (item.maintenanceRecordId != null)
                          'Bakım kaydına bağlı',
                      ].join(' • ')),
                      trailing: IconButton(
                        tooltip: 'Sil',
                        onPressed: _busy ? null : () => _delete(item, reload),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _upload(reload),
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Belge veya fotoğraf ekle'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
