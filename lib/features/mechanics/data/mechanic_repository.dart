import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../../core/utils/formatters.dart';
import 'mechanic_model.dart';

enum MechanicSort { rating, price, reviews }

class MechanicRepository {
  MechanicRepository({bool? useSupabase, SupabaseClient? supabaseClient})
      : useSupabase = useSupabase ?? SupabaseConfig.useSupabaseMechanics,
        _supabaseClientOverride = supabaseClient;

  final bool useSupabase;
  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _supabaseClient =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  bool get isConfigured {
    if (useSupabase) return _supabaseClient != null;
    try { Firebase.app(); return true; } catch (_) { return false; }
  }

  String? get uid {
    if (useSupabase) {
      try { return _supabaseClient?.auth.currentUser?.id; } catch (_) { return null; }
    }
    try { return FirebaseAuth.instance.currentUser?.uid; } catch (_) { return null; }
  }

  Future<List<MechanicModel>> fetchMechanics() async {
    if (useSupabase) {
      final client = _supabaseClient;
      if (client == null) throw StateError('Supabase yapılandırması eksik.');
      final rows = await client.rpc('discover_mechanics');
      return (rows as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MechanicModel.fromSupabaseMap)
          .toList();
    }
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    final snapshot = await FirebaseFirestore.instance.collection('mechanics').get();
    return snapshot.docs.map(MechanicModel.fromFirestore).toList();
  }

  Stream<Set<String>> favoriteIds() {
    if (useSupabase) {
      final client = _supabaseClient;
      final activeUid = uid;
      if (client == null || activeUid == null) {
        return Stream.value(const <String>{});
      }
      return client
          .from('mechanic_favorites')
          .stream(primaryKey: ['user_id', 'mechanic_id'])
          .eq('user_id', activeUid)
          .map(
            (rows) => rows
                .map((row) => row['mechanic_id'] as String?)
                .whereType<String>()
                .toSet(),
          );
    }
    if (!isConfigured || uid == null) return Stream.value(const {});
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('favoriteMechanics')
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  SupabaseClient _requireClient() {
    final client = _supabaseClient;
    if (client == null) throw StateError('Supabase yapılandırması eksik.');
    return client;
  }

  /// Null when the profile no longer exists or is not active.
  Future<MechanicModel?> fetchMechanic(String id) async {
    final rows = await _requireClient()
        .rpc('discover_mechanics', params: {'p_mechanic_id': id}) as List;
    return rows.isEmpty
        ? null
        : MechanicModel.fromSupabaseMap(rows.first as Map<String, dynamic>);
  }

  Future<List<MechanicReview>> fetchReviews(String mechanicId) async {
    final rows = await _requireClient().rpc('list_mechanic_reviews',
        params: {'p_mechanic_id': mechanicId}) as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(MechanicReview.fromMap)
        .toList();
  }

  /// The caller's own review of a job, or null when none was written yet.
  Future<({int rating, String comment})?> fetchMyReview(String jobId) async {
    final row = await _requireClient()
        .from('mechanic_reviews')
        .select('rating, comment')
        .eq('service_job_id', jobId)
        .maybeSingle();
    if (row == null) return null;
    return (
      rating: (row['rating'] as num).toInt(),
      comment: row['comment'] as String? ?? '',
    );
  }

  Future<void> submitReview(
      {required String jobId,
      required int rating,
      required String comment}) async {
    if (rating < 1 || rating > 5) {
      throw StateError('Lütfen 1 ile 5 arasında bir puan seçin.');
    }
    await _requireClient().rpc('submit_mechanic_review', params: {
      'p_job_id': jobId,
      'p_rating': rating,
      'p_comment': comment.trim(),
    });
  }

  Future<void> setFavorite(String mechanicId, bool favorite) async {
    if (useSupabase) {
      final client = _supabaseClient;
      if (client == null) throw StateError('Supabase yapılandırması eksik.');
      final activeUid = uid;
      if (activeUid == null) {
        throw StateError('Aktif Supabase oturumu bulunamadı.');
      }
      final trimmedMechanicId = mechanicId.trim();
      if (trimmedMechanicId.isEmpty) {
        throw ArgumentError.value(mechanicId, 'mechanicId', 'Geçersiz usta kimliği.');
      }
      if (favorite) {
        await client.from('mechanic_favorites').upsert(
          {'user_id': activeUid, 'mechanic_id': trimmedMechanicId},
          onConflict: 'user_id,mechanic_id',
        );
      } else {
        await client
            .from('mechanic_favorites')
            .delete()
            .eq('user_id', activeUid)
            .eq('mechanic_id', trimmedMechanicId);
      }
      return;
    }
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
    final normalized = foldTurkish(query);
    final result = input.where((mechanic) {
      final text = foldTurkish('${mechanic.name} ${mechanic.businessName ?? ''} ${mechanic.address ?? ''} ${mechanic.categories.join(' ')} ${mechanic.services.join(' ')}');
      return (normalized.isEmpty || text.contains(normalized)) &&
          (category == null || mechanic.categories.contains(category)) &&
          (minimumRating == null || (mechanic.rating ?? 0) >= minimumRating) &&
          (!openOnly || mechanic.isOpen == true);
    }).toList();
    result.sort((a, b) {
      double value(MechanicModel mechanic) => switch (sort) {
        MechanicSort.rating => mechanic.rating ?? -1,
        MechanicSort.price => mechanic.startingPrice ?? double.infinity,
        MechanicSort.reviews => (mechanic.reviewCount ?? 0).toDouble(),
      };
      final comparison = value(a).compareTo(value(b));
      return sort == MechanicSort.price ? comparison : -comparison;
    });
    return result;
  }
}
