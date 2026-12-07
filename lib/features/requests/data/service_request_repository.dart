import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'service_request_model.dart';

class ServiceRequestRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  String? get uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  bool get isConfigured {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _ready() {
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (uid == null) throw StateError('Aktif oturum bulunamadı.');
  }

  Future<ServiceRequestModel> createRequest(ServiceRequestModel request) async {
    _ready();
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
    final request =
        await _db.collection('serviceRequests').doc(offer.requestId).get();
    if (!request.exists || request.data()?['userUid'] != uid) {
      throw StateError('Bu teklife erişim yetkiniz yok.');
    }
    await _db.collection('serviceOffers').doc(offer.id).update(
        {'status': 'rejected', 'updatedAt': FieldValue.serverTimestamp()});
  }
}
