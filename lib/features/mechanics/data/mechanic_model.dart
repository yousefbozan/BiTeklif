import 'package:cloud_firestore/cloud_firestore.dart';

class MechanicModel {
  const MechanicModel({
    required this.id,
    required this.name,
    this.logoUrl,
    this.coverUrl,
    this.address,
    this.phone,
    this.latitude,
    this.longitude,
    this.categories = const [],
    this.services = const [],
    this.rating,
    this.reviewCount,
    this.startingPrice,
    this.distanceKm,
    this.isOpen,
    this.verified = false,
    this.gallery = const [],
    this.hours = const {},
  });

  final String id;
  final String name;
  final String? logoUrl;
  final String? coverUrl;
  final String? address;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final List<String> categories;
  final List<String> services;
  final double? rating;
  final int? reviewCount;
  final double? startingPrice;
  final double? distanceKm;
  final bool? isOpen;
  final bool verified;
  final List<String> gallery;
  final Map<String, String> hours;

  factory MechanicModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    double? number(dynamic value) => (value as num?)?.toDouble();
    return MechanicModel(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      logoUrl: data['logoUrl'] as String?,
      coverUrl: data['coverUrl'] as String?,
      address: data['address'] as String?,
      phone: data['phone'] as String?,
      latitude: number(data['latitude']),
      longitude: number(data['longitude']),
      categories: List<String>.from(data['categories'] ?? const []),
      services: List<String>.from(data['services'] ?? const []),
      rating: number(data['rating']),
      reviewCount: (data['reviewCount'] as num?)?.toInt(),
      startingPrice: number(data['startingPrice']),
      distanceKm: number(data['distanceKm']),
      isOpen: data['isOpen'] as bool?,
      verified: data['verified'] as bool? ?? false,
      gallery: List<String>.from(data['gallery'] ?? const []),
      hours: Map<String, String>.from(data['hours'] ?? const {}),
    );
  }

  factory MechanicModel.fromSupabaseMap(Map<String, dynamic> data) {
    double? number(dynamic value) => (value as num?)?.toDouble();
    final specializations =
        List<String>.from(data['specializations'] ?? const <String>[]);
    final categories = data['categories'] is List
        ? List<String>.from(data['categories'] as List)
        : specializations;
    final services = data['services'] is List
        ? List<String>.from(data['services'] as List)
        : specializations;
    return MechanicModel(
      id: data['id'] as String? ?? '',
      name: (data['display_name'] ?? data['name']) as String? ?? '',
      logoUrl: data['logo_url'] as String?,
      coverUrl: data['cover_url'] as String?,
      address: data['address'] as String?,
      phone: data['phone'] as String?,
      latitude: number(data['latitude']),
      longitude: number(data['longitude']),
      categories: categories,
      services: services,
      rating: number(data['rating']),
      reviewCount: (data['review_count'] as num?)?.toInt(),
      startingPrice: number(data['starting_price']),
      distanceKm: number(data['distance_km']),
      isOpen: (data['is_open'] ?? data['is_active']) as bool?,
      verified: (data['is_verified'] ?? data['verified']) as bool? ?? false,
      gallery: List<String>.from(data['gallery'] ?? const <String>[]),
      hours: Map<String, String>.from(data['hours'] ?? const <String, String>{}),
    );
  }
}
