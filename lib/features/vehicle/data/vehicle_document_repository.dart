import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../../core/utils/image_input.dart';

const vehicleDocumentTypes = <String, String>{
  'photo': 'Araç fotoğrafı',
  'registration': 'Ruhsat',
  'inspection': 'Muayene',
  'insurance': 'Trafik sigortası',
  'casco': 'Kasko',
  'invoice': 'Fatura / servis fişi',
  'other': 'Diğer',
};

class VehicleDocument {
  const VehicleDocument({
    required this.id,
    required this.type,
    required this.storagePath,
    required this.isImage,
    this.fileName,
    this.maintenanceRecordId,
    this.createdAt,
    this.signedUrl,
  });

  final String id, type, storagePath;
  final bool isImage;
  final String? fileName, maintenanceRecordId, signedUrl;
  final DateTime? createdAt;

  String get typeLabel => vehicleDocumentTypes[type] ?? 'Belge';

  factory VehicleDocument.fromMap(Map<String, dynamic> data,
          {String? signedUrl}) =>
      VehicleDocument(
        id: data['id'] as String,
        type: data['document_type'] as String? ?? 'other',
        storagePath: data['storage_path'] as String? ?? '',
        isImage:
            (data['content_type'] as String? ?? '').startsWith('image/'),
        fileName: data['file_name'] as String?,
        maintenanceRecordId: data['maintenance_record_id'] as String?,
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
        signedUrl: signedUrl,
      );
}

/// Files live in a private bucket under `uid/vehicleId/…` and are only ever
/// opened through short-lived signed URLs.
class VehicleDocumentRepository {
  VehicleDocumentRepository({SupabaseClient? client}) : _override = client;

  static const bucket = 'sanai360-vehicle-documents';

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  String get _uid =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Future<List<VehicleDocument>> fetchDocuments(String vehicleId) async {
    final rows = await _client
        .from('vehicle_documents')
        .select()
        .eq('vehicle_id', vehicleId)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];
    final signed = await _client.storage.from(bucket).createSignedUrls(
        [for (final row in rows) row['storage_path'] as String], 3600);
    final urls = {for (final item in signed) item.path: item.signedUrl};
    return [
      for (final row in rows)
        VehicleDocument.fromMap(row, signedUrl: urls[row['storage_path']])
    ];
  }

  Future<void> upload({
    required String vehicleId,
    required String type,
    required PickedImage image,
    String? maintenanceRecordId,
  }) async {
    final uid = _uid;
    final path = '$uid/$vehicleId/'
        '${DateTime.now().microsecondsSinceEpoch}.${image.extension}';
    final storage = _client.storage.from(bucket);
    try {
      await storage.uploadBinary(path, image.bytes,
          fileOptions: FileOptions(contentType: image.mimeType));
      try {
        await _client.from('vehicle_documents').insert({
          'vehicle_id': vehicleId,
          'document_type': type,
          'storage_bucket': bucket,
          'storage_path': path,
          'file_name': image.name,
          'content_type': image.mimeType,
          'size_bytes': image.bytes.length,
          'uploaded_by': uid,
          'maintenance_record_id': maintenanceRecordId,
        });
      } catch (_) {
        // Without its row the file would be unreachable for the user.
        await storage.remove([path]);
        rethrow;
      }
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }

  Future<void> delete(VehicleDocument document) async {
    try {
      await _client.storage.from(bucket).remove([document.storagePath]);
      await _client.from('vehicle_documents').delete().eq('id', document.id);
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
