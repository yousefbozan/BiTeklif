import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'mechanic_model.dart';

enum MechanicSort { rating, price, distance, reviews }

class MechanicRepository {
  bool get isConfigured {
    try { Firebase.app(); return true; } catch (_) { return false; }
  }

  String? get uid {
    try { return FirebaseAuth.instance.currentUser?.uid; } catch (_) { return null; }
  }

  Future<List<MechanicModel>> fetchMechanics() async {
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    final snapshot = await FirebaseFirestore.instance.collection('mechanics').get();
    return snapshot.docs.map(MechanicModel.fromFirestore).toList();
  }

  Stream<Set<String>> favoriteIds() {
    if (!isConfigured || uid == null) return Stream.value(const {});
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('favoriteMechanics')
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Future<void> setFavorite(String mechanicId, bool favorite) async {
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (uid == null) throw StateError('Aktif oturum bulunamadı.');
    final ref = FirebaseFirestore.instance.collection('users').doc(uid).collection('favoriteMechanics').doc(mechanicId);
    if (favorite) {
      await ref.set({'mechanicId': mechanicId, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  List<MechanicModel> filterAndSort(List<MechanicModel> input, {
    String query = '',
    String? category,
    double? minimumRating,
    bool openOnly = false,
    MechanicSort sort = MechanicSort.rating,
  }) {
    final normalized = query.trim().toLowerCase();
    final result = input.where((mechanic) {
      final text = '${mechanic.name} ${mechanic.address ?? ''} ${mechanic.categories.join(' ')} ${mechanic.services.join(' ')}'.toLowerCase();
      return (normalized.isEmpty || text.contains(normalized)) &&
          (category == null || mechanic.categories.contains(category)) &&
          (minimumRating == null || (mechanic.rating ?? 0) >= minimumRating) &&
          (!openOnly || mechanic.isOpen == true);
    }).toList();
    result.sort((a, b) {
      double value(MechanicModel mechanic) => switch (sort) {
        MechanicSort.rating => mechanic.rating ?? -1,
        MechanicSort.price => mechanic.startingPrice ?? double.infinity,
        MechanicSort.distance => mechanic.distanceKm ?? double.infinity,
        MechanicSort.reviews => (mechanic.reviewCount ?? 0).toDouble(),
      };
      final comparison = value(a).compareTo(value(b));
      return sort == MechanicSort.distance || sort == MechanicSort.price ? comparison : -comparison;
    });
    return result;
  }
}
