import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';
import 'service_request_model.dart';

class ServiceRequestRepository {
  ServiceRequestRepository({bool? useSupabase, SupabaseClient? supabaseClient})
      : useSupabase = useSupabase ?? SupabaseConfig.useSupabaseServiceRequests,
        _supabaseClientOverride = supabaseClient;

  final bool useSupabase;
  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _supabaseClient =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  String? get uid {
    if (useSupabase) {
      try {
        return _supabaseClient?.auth.currentUser?.id;
      } catch (_) {
        return null;
      }
    }
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  bool get isConfigured {
    if (useSupabase) return _supabaseClient != null;
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _ready() {
    if (useSupabase) {
      if (_supabaseClient == null) {
        throw StateError('Supabase yapılandırması eksik.');
      }
      if (uid == null) {
        throw StateError('Aktif Supabase oturumu bulunamadı.');
      }
      return;
    }
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (uid == null) throw StateError('Aktif oturum bulunamadı.');
  }

  static const photoBucket = 'sanai360-service-request-media';
  static const maxPhotos = 5;

  Future<List<ServiceCategory>> fetchCategories() async {
    final client = _supabaseClient;
    if (client == null) throw StateError('Supabase yapılandırması eksik.');
    final rows = await client
        .from('service_categories')
        .select('id, name, description')
        .eq('is_active', true)
        .order('sort_order', ascending: true);
    return rows.map(ServiceCategory.fromMap).toList();
  }

  /// One request of the signed-in customer, or null when it is not visible.
  Future<ServiceRequestModel?> fetchRequest(String id) async {
    _ready();
    final row = await _supabaseClient!
        .from('service_requests')
        .select('*, service_categories(name)')
        .eq('id', id)
        .eq('customer_id', uid!)
        .maybeSingle();
    if (row == null) return null;
    final category = row['service_categories'];
    return ServiceRequestModel.fromSupabaseMap({
      ...row,
      if (category is Map) 'category_name': category['name'],
    });
  }

  /// Saves the draft, uploads its photos and shares it with [businessIds].
  ///
  /// The steps are separate server calls. When a later one fails the draft
  /// stays, and [onDraftSaved] lets the form retry with [draftId] instead of
  /// creating a second request. [onPhotoUploaded] reports finished photos.
  Future<ServiceRequestModel> createRequest(
    ServiceRequestModel request, {
    List<String> businessIds = const [],
    List<RequestPhoto> photos = const [],
    String? draftId,
    void Function(String id)? onDraftSaved,
    void Function(RequestPhoto photo)? onPhotoUploaded,
  }) async {
    _ready();
    if (useSupabase) {
      final client = _supabaseClient!;
      final activeUid = uid!;
      if (businessIds.isEmpty) {
        throw StateError('Talebin iletileceği en az bir işletme seçin.');
      }
      final vehicle = await client
          .from('vehicles')
          .select('id')
          .eq('id', request.vehicleId.trim())
          .eq('owner_id', activeUid)
          .maybeSingle();
      if (vehicle == null) {
        throw StateError('Bu araca erişim yetkiniz yok.');
      }
      final categoryId = request.categoryId ??
          await _resolveSupabaseCategoryId(client, request.serviceCategory);
      final values = request.toSupabaseDraftMap(
          customerId: activeUid, categoryId: categoryId);
      final saved = draftId == null
          ? await client
              .from('service_requests')
              .insert(values)
              .select()
              .single()
          : await client
              .from('service_requests')
              .update(values)
              .eq('id', draftId)
              .select()
              .single();
      final requestId = saved['id'] as String;
      onDraftSaved?.call(requestId);
      for (final photo in photos) {
        await _uploadPhoto(client, activeUid, requestId, photo);
        onPhotoUploaded?.call(photo);
      }
      await client.rpc('submit_service_request_to_businesses', params: {
        'p_request_id': requestId,
        'p_business_ids': businessIds,
      });
      return ServiceRequestModel.fromSupabaseMap(
          {...saved, 'status': 'submitted'});
    }
    final ref = _db.collection('serviceRequests').doc();
    final data = request.toFirestore()
      ..['userUid'] = uid
      ..['status'] = ServiceRequestStatus.submitted.name;
    await ref.set(data);
    return ServiceRequestModel(
        id: ref.id,
        userUid: uid!,
        vehicleId: request.vehicleId,
        serviceCategory: request.serviceCategory,
        description: request.description,
        photoUrls: request.photoUrls,
        preferredDate: request.preferredDate,
        timeSlot: request.timeSlot,
        mechanicIds: request.mechanicIds,
        deliveryPreference: request.deliveryPreference,
        status: ServiceRequestStatus.submitted);
  }

  Future<void> _uploadPhoto(SupabaseClient client, String activeUid,
      String requestId, RequestPhoto photo) async {
    final path = '$activeUid/$requestId/'
        '${DateTime.now().microsecondsSinceEpoch}.${photo.extension}';
    await client.storage.from(photoBucket).uploadBinary(path, photo.bytes,
        fileOptions: FileOptions(contentType: photo.mimeType));
    await client.from('service_request_photos').insert({
      'request_id': requestId,
      'storage_bucket': photoBucket,
      'storage_path': path,
      'content_type': photo.mimeType,
      'size_bytes': photo.bytes.length,
      'uploaded_by': activeUid,
    });
  }

  /// Short-lived links to the photos of a request the caller may read.
  Future<List<String>> fetchPhotoUrls(String requestId) async {
    _ready();
    final client = _supabaseClient!;
    final rows = await client
        .from('service_request_photos')
        .select('storage_path')
        .eq('request_id', requestId)
        .order('created_at', ascending: true);
    if (rows.isEmpty) return const [];
    final signed = await client.storage.from(photoBucket).createSignedUrls(
        [for (final row in rows) row['storage_path'] as String], 3600);
    return [for (final item in signed) item.signedUrl];
  }

  Stream<List<ServiceRequestModel>> watchRequests() {
    if (useSupabase) {
      final client = _supabaseClient;
      final activeUid = uid;
      if (client == null || activeUid == null) {
        return Stream.value(const <ServiceRequestModel>[]);
      }
      return _watchSupabaseRequests(client, activeUid);
    }
    if (!isConfigured || uid == null) return Stream.value(const []);
    return _db
        .collection('serviceRequests')
        .where('userUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ServiceRequestModel.fromFirestore).toList());
  }

  Stream<List<ServiceRequestModel>> _watchSupabaseRequests(
      SupabaseClient client, String activeUid) async* {
    // Realtime rows carry only the category id.
    final names = {
      for (final item in await fetchCategories()) item.id: item.name
    };
    yield* client
        .from('service_requests')
        .stream(primaryKey: ['id'])
        .eq('customer_id', activeUid)
        .order('created_at', ascending: false)
        .map((rows) => [
              for (final row in rows)
                ServiceRequestModel.fromSupabaseMap({
                  ...row,
                  'category_name':
                      names[row['category_id']] ?? 'Servis talebi',
                })
            ]);
  }

  Stream<List<ServiceOfferModel>> watchOffers(String requestId) {
    if (useSupabase) {
      final client = _supabaseClient;
      final activeUid = uid;
      if (client == null || activeUid == null) {
        return Stream.value(const <ServiceOfferModel>[]);
      }
      return client
          .from('service_quotes')
          .stream(primaryKey: ['id'])
          .eq('request_id', requestId)
          // The change feed has no names; the RPC joins mechanic, business
          // and rating after checking that the caller owns the request.
          .asyncMap((_) => _fetchOffers(client, requestId));
    }
    if (!isConfigured) return Stream.value(const []);
    return _db
        .collection('serviceOffers')
        .where('requestId', isEqualTo: requestId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ServiceOfferModel.fromFirestore).toList());
  }

  Future<List<ServiceOfferModel>> _fetchOffers(
      SupabaseClient client, String requestId) async {
    final rows = await client.rpc('get_request_quotes',
        params: {'p_request_id': requestId}) as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(ServiceOfferModel.fromSupabaseMap)
        .toList();
  }

  Future<void> acceptOffer(
      ServiceRequestModel request, ServiceOfferModel offer) async {
    _ready();
    if (offer.requestId != request.id) {
      throw StateError('Teklif bu taleple eşleşmiyor.');
    }
    if (useSupabase) {
      try {
        await _supabaseClient!.rpc('accept_service_quote', params: {
          'p_quote_id': offer.id,
        });
      } catch (error) {
        throw StateError(friendlyError(error));
      }
      return;
    }
    final requestRef = _db.collection('serviceRequests').doc(request.id);
    final snapshot = await requestRef.get();
    if (!snapshot.exists || snapshot.data()?['userUid'] != uid) {
      throw StateError('Bu talebe erişim yetkiniz yok.');
    }
    if (snapshot.data()?['status'] == ServiceRequestStatus.accepted.name) {
      throw StateError('Bu talep için zaten bir teklif kabul edildi.');
    }
    final offerSnapshot =
        await _db.collection('serviceOffers').doc(offer.id).get();
    if (!offerSnapshot.exists ||
        offerSnapshot.data()?['requestId'] != request.id ||
        offerSnapshot.data()?['status'] != 'pending') {
      throw StateError('Teklif artık geçerli değil.');
    }
    final offers = await _db
        .collection('serviceOffers')
        .where('requestId', isEqualTo: request.id)
        .get();
    final batch = _db.batch();
    batch.update(requestRef, {
      'status': ServiceRequestStatus.accepted.name,
      'selectedOfferId': offer.id,
      'updatedAt': FieldValue.serverTimestamp()
    });
    for (final item in offers.docs) {
      batch.update(item.reference, {
        'status': item.id == offer.id ? 'accepted' : 'notSelected',
        'updatedAt': FieldValue.serverTimestamp()
      });
    }
    await batch.commit();
  }

  Future<void> rejectOffer(ServiceOfferModel offer) async {
    _ready();
    if (useSupabase) {
      try {
        await _supabaseClient!
            .rpc('reject_service_quote', params: {'p_quote_id': offer.id});
      } catch (error) {
        throw StateError(friendlyError(error));
      }
      return;
    }
    final request =
        await _db.collection('serviceRequests').doc(offer.requestId).get();
    if (!request.exists || request.data()?['userUid'] != uid) {
      throw StateError('Bu teklife erişim yetkiniz yok.');
    }
    await _db.collection('serviceOffers').doc(offer.id).update(
        {'status': 'rejected', 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<String> _resolveSupabaseCategoryId(
    SupabaseClient client,
    String category,
  ) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) {
      throw StateError('Geçerli servis kategorisi bulunamadı.');
    }
    final uuidPattern = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    final query = client
        .from('service_categories')
        .select('id')
        .eq('is_active', true);
    final row = uuidPattern.hasMatch(trimmed)
        ? await query.eq('id', trimmed).maybeSingle()
        : await query.eq('name', trimmed).maybeSingle();
    if (row == null || row['id'] is! String) {
      throw StateError('Geçerli servis kategorisi bulunamadı.');
    }
    return row['id'] as String;
  }
}
