import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';
import 'mechanic_model.dart';

enum MechanicSort { rating, price, distance, reviews }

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

  bool get isDemoMode => !useSupabase && kDebugMode && !isConfigured;

  static final Set<String> _demoFavorites = <String>{};
  static final _demoFavoriteChanges = StreamController<Set<String>>.broadcast();

  static const _demoMechanics = <MechanicModel>[
    MechanicModel(
      id: 'demo-maslak',
      name: 'Maslak Oto Bosch Car Service',
      address: 'Maslak, İstanbul',
      categories: ['Mekanik', 'Periyodik bakım'],
      services: ['Oto Tamir', 'Yağ değişimi', 'Periyodik bakım', 'Kaporta & Boya', 'Kaporta', 'Boya', 'Lastik', 'Oto Elektrik', 'Oto Yıkama', 'Çekici', 'Ekspertiz', 'Rot balans', 'Akü', 'Araç yıkama', 'Yol yardım', 'Araç kontrolü'],
      rating: 4.9, reviewCount: 248, distanceKm: 2.4,
      startingPrice: 1500, verified: true, isOpen: true,
    ),
    MechanicModel(
      id: 'demo-istinye',
      name: 'İstinye Garage',
      address: 'İstinye, İstanbul',
      categories: ['BMW', 'Mercedes', 'Mekanik'],
      services: ['Oto Tamir', 'Periyodik bakım', 'Oto Elektrik', 'Kaporta & Boya', 'Kaporta', 'Boya', 'Lastik', 'Oto Yıkama', 'Çekici', 'Ekspertiz', 'Jant', 'Elektrik', 'Detaylı temizlik', 'Araç taşıma', 'Araç kontrolü'],
      rating: 4.8, reviewCount: 186, distanceKm: 3.1,
      startingPrice: 2200, verified: true, isOpen: false,
    ),
    MechanicModel(
      id: 'demo-ayazaga',
      name: 'Ayazağa Otomotiv',
      address: 'Ayazağa, İstanbul',
      categories: ['Lastik', 'Fren', 'Ön düzen'],
      services: ['Oto Tamir', 'Periyodik bakım', 'Lastik', 'Kaporta & Boya', 'Kaporta', 'Boya', 'Oto Elektrik', 'Oto Yıkama', 'Çekici', 'Ekspertiz', 'Rot balans', 'Akü', 'Araç yıkama', 'Yol yardım', 'Araç kontrolü'],
      rating: 4.7, reviewCount: 132, distanceKm: 4.8,
      startingPrice: 900, verified: true, isOpen: true,
    ),
  ];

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
      final rows = await client
          .from('mechanic_profiles')
          .select()
          .eq('is_active', true)
          .order('display_name', ascending: true);
      return (rows as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MechanicModel.fromSupabaseMap)
          .toList();
    }
    if (isDemoMode) return List<MechanicModel>.of(_demoMechanics);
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
    if (isDemoMode) return _demoFavoriteIds();
    if (!isConfigured || uid == null) return Stream.value(const {});
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('favoriteMechanics')
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Stream<Set<String>> _demoFavoriteIds() async* {
    yield Set<String>.of(_demoFavorites);
    yield* _demoFavoriteChanges.stream;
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
    if (isDemoMode) {
      if (favorite) {
        _demoFavorites.add(mechanicId);
      } else {
        _demoFavorites.remove(mechanicId);
      }
      _demoFavoriteChanges.add(Set<String>.of(_demoFavorites));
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
    String normalize(String value) =>
        value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase()
            .replaceAll('ı', 'i').replaceAll('ş', 's')
            .replaceAll('ğ', 'g').replaceAll('ü', 'u')
            .replaceAll('ö', 'o').replaceAll('ç', 'c');
    final normalized = normalize(query.trim());
    final result = input.where((mechanic) {
      final text = normalize('${mechanic.name} ${mechanic.address ?? ''} ${mechanic.categories.join(' ')} ${mechanic.services.join(' ')}');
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
