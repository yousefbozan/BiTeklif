import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'valet_model.dart';

class ValetRepository {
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

  Future<ValetReservation> createReservation(
      ValetReservation reservation) async {
    _ready();
    if (reservation.fee < 0) throw StateError('Geçersiz vale ücreti.');
    final ref = _db.collection('valetReservations').doc();
    final data = reservation.toFirestore()
      ..['userUid'] = uid
      ..['status'] = ValetStatus.awaitingAssignment.name;
    await ref.set(data);
    return ValetReservation.fromFirestore(await ref.get());
  }

  Stream<List<ValetReservation>> watchReservations() {
    if (!isConfigured || uid == null) return Stream.value(const []);
    return _db
        .collection('valetReservations')
        .where('userUid', isEqualTo: uid)
        .orderBy('scheduledAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ValetReservation.fromFirestore).toList());
  }

  Future<void> confirmPickup(String id,
      {required int mileage,
      required bool keyHandedOver,
      List<String> photos = const []}) async {
    _ready();
    final ref = _db.collection('valetReservations').doc(id);
    final doc = await ref.get();
    if (!doc.exists || doc.data()?['userUid'] != uid) {
      throw StateError('Bu rezervasyona erişim yetkiniz yok.');
    }
    await ref.update({
      'pickupMileage': mileage,
      'pickupPhotos': photos,
      'keyHandedOver': keyHandedOver,
      'customerConfirmed': true,
      'status': ValetStatus.pickedUp.name,
      'updatedAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> confirmReturn(String id,
      {required int mileage, List<String> photos = const []}) async {
    _ready();
    final ref = _db.collection('valetReservations').doc(id);
    final doc = await ref.get();
    if (!doc.exists || doc.data()?['userUid'] != uid) {
      throw StateError('Bu rezervasyona erişim yetkiniz yok.');
    }
    await ref.update({
      'returnMileage': mileage,
      'returnPhotos': photos,
      'customerConfirmed': true,
      'status': ValetStatus.returned.name,
      'updatedAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> createTransportRequest(TransportReservation reservation) async {
    _ready();
    await _db.collection('transportReservations').add({
      'userUid': uid,
      'valetReservationId': reservation.valetReservationId,
      'destinationAddress': reservation.destinationAddress,
      'scheduledAt': Timestamp.fromDate(reservation.scheduledAt),
      'estimatedFee': reservation.estimatedFee,
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp()
    });
  }
}
