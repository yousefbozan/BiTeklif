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
    this.bio,
    this.yearsExperience,
    this.businessId,
    this.businessName,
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
  /// Turkish day name → `09:00 - 18:00`. Empty when no hours are published.
  final Map<String, String> hours;
  final String? bio;
  final int? yearsExperience;

  /// The active business the mechanic works for; requests go to a business.
  final String? businessId;
  final String? businessName;

  static const weekDays = <String, String>{
    'mon': 'Pazartesi',
    'tue': 'Salı',
    'wed': 'Çarşamba',
    'thu': 'Perşembe',
    'fri': 'Cuma',
    'sat': 'Cumartesi',
    'sun': 'Pazar',
  };

  static Map<String, String> hoursFromJson(Object? json) {
    if (json is! Map || json.isEmpty) return const {};
    return {
      for (final day in weekDays.entries)
        day.value: json[day.key] is Map
            ? '${json[day.key]['open']} - ${json[day.key]['close']}'
            : 'Kapalı',
    };
  }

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
      isOpen: data['is_open'] as bool?,
      verified: (data['is_verified'] ?? data['verified']) as bool? ?? false,
      gallery: List<String>.from(data['gallery'] ?? const <String>[]),
      hours: hoursFromJson(data['working_hours']),
      bio: data['bio'] as String?,
      yearsExperience: (data['years_experience'] as num?)?.toInt(),
      businessId: data['business_id'] as String?,
      businessName: data['business_name'] as String?,
    );
  }
}

class MechanicReview {
  const MechanicReview({
    required this.id,
    required this.rating,
    required this.comment,
    required this.reviewerName,
    this.vehicleLabel,
    this.createdAt,
  });

  final String id;
  final int rating;
  final String comment;
  final String reviewerName;
  final String? vehicleLabel;
  final DateTime? createdAt;

  factory MechanicReview.fromMap(Map<String, dynamic> data) => MechanicReview(
        id: data['id'] as String? ?? '',
        rating: (data['rating'] as num?)?.toInt() ?? 0,
        comment: data['comment'] as String? ?? '',
        reviewerName: data['reviewer_name'] as String? ?? 'Müşteri',
        vehicleLabel: data['vehicle_label'] as String?,
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
      );
}
