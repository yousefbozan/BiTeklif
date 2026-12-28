import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

  Future<ServiceRequestModel> createRequest(ServiceRequestModel request) async {
    _ready();
    if (useSupabase) {
      final client = _supabaseClient!;
      final activeUid = uid!;
      final vehicle = await client
          .from('vehicles')
          .select('id')
          .eq('id', request.vehicleId.trim())
          .eq('owner_id', activeUid)
          .maybeSingle();
      if (vehicle == null) {
        throw StateError('Bu araca erişim yetkiniz yok.');
      }
      final categoryId = await _resolveSupabaseCategoryId(
        client,
        request.serviceCategory,
      );
      final inserted = await client
          .from('service_requests')
          .insert(
            request.toSupabaseDraftMap(
              customerId: activeUid,
              categoryId: categoryId,
            ),
          )
          .select()
          .single();
      final requestId = inserted['id'] as String;
      await client.rpc('submit_service_request', params: {
        'p_request_id': requestId,
      });
      final submitted = Map<String, dynamic>.from(inserted)
        ..['status'] = 'submitted';
      return ServiceRequestModel.fromSupabaseMap(submitted);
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

  Stream<List<ServiceRequestModel>> watchRequests() {
    if (useSupabase) {
      final client = _supabaseClient;
      final activeUid = uid;
      if (client == null || activeUid == null) {
        return Stream.value(const <ServiceRequestModel>[]);
      }
      return client
          .from('service_requests')
          .stream(primaryKey: ['id'])
          .eq('customer_id', activeUid)
          .order('created_at', ascending: false)
          .map(
            (rows) => rows.map(ServiceRequestModel.fromSupabaseMap).toList(),
          );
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
          .order('created_at', ascending: false)
          .map((rows) => rows.map(ServiceOfferModel.fromSupabaseMap).toList());
    }
    if (!isConfigured) return Stream.value(const []);
    return _db
        .collection('serviceOffers')
        .where('requestId', isEqualTo: requestId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ServiceOfferModel.fromFirestore).toList());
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
        throw _mapQuoteRpcError(error);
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
      throw StateError(
        'Teklif reddetme işlemi için sunucu RPC desteği henüz tanımlı değil.',
      );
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

  StateError _mapQuoteRpcError(Object error) {
    final message = error.toString();
    if (message.contains('Authentication required') ||
        message.contains('Aktif Supabase oturumu')) {
      return StateError('Aktif Supabase oturumu bulunamadı.');
    }
    if (message.contains('Quote is not available')) {
      return StateError('Teklif artık geçerli değil.');
    }
    if (message.contains('Request is not owned by this user')) {
      return StateError('Bu talebe erişim yetkiniz yok.');
    }
    return StateError(message);
  }
}
