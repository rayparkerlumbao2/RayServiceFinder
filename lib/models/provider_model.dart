import 'service_model.dart';

class ProviderModel {
  final String id;
  final String name;
  final String businessName;
  final String category;
  final String shortDescription;
  final String bio;
  final String location;
  final String? barangay;
  final String? city;
  final String? municipality;
  final String contactPhone;
  final String contactEmail;
  final double rating;
  final int reviewCount;
  final int experienceYears;
  final bool isAvailable;
  final List<String> badges;
  final String avatarInitials;
  final int avatarColorHex;
  final String? photoUrl;
  final List<ServiceModel> services;

  const ProviderModel({
    required this.id,
    required this.name,
    required this.businessName,
    required this.category,
    required this.shortDescription,
    required this.bio,
    required this.location,
    this.barangay,
    this.city,
    this.municipality,
    required this.contactPhone,
    required this.contactEmail,
    required this.rating,
    required this.reviewCount,
    required this.experienceYears,
    required this.isAvailable,
    required this.badges,
    required this.avatarInitials,
    required this.avatarColorHex,
    this.photoUrl,
    required this.services,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'businessName': businessName,
      'category': category,
      'shortDescription': shortDescription,
      'bio': bio,
      'location': location,
      'barangay': barangay ?? '',
      'city': city ?? '',
      'municipality': municipality ?? '',
      'contactPhone': contactPhone,
      'contactEmail': contactEmail,
      'rating': rating,
      'reviewCount': reviewCount,
      'experienceYears': experienceYears,
      'isAvailable': isAvailable,
      'badges': badges,
      'avatarInitials': avatarInitials,
      'avatarColorHex': avatarColorHex,
      'photoUrl': photoUrl ?? '',
      'services': services.map((s) => s.toMap()).toList(),
    };
  }

  factory ProviderModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawServices = map['services'] as List<dynamic>? ?? [];
    final serviceList = rawServices.map((item) {
      if (item is Map<String, dynamic>) {
        return ServiceModel.fromMap(item);
      } else if (item is Map) {
        return ServiceModel.fromMap(Map<String, dynamic>.from(item));
      }
      return null;
    }).whereType<ServiceModel>().toList();

    final rawBadges = map['badges'] as List<dynamic>? ?? [];
    final badgeList = rawBadges.map((e) => e.toString()).toList();

    return ProviderModel(
      id: docId,
      name: map['name'] ?? '',
      businessName: map['businessName'] ?? '',
      category: map['category'] ?? '',
      shortDescription: map['shortDescription'] ?? '',
      bio: map['bio'] ?? '',
      location: map['location'] ?? '',
      barangay: map['barangay'] as String?,
      city: map['city'] as String?,
      municipality: map['municipality'] as String?,
      contactPhone: map['contactPhone'] ?? '',
      contactEmail: map['contactEmail'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      experienceYears: (map['experienceYears'] as num?)?.toInt() ?? 1,
      isAvailable: map['isAvailable'] ?? true,
      badges: badgeList,
      avatarInitials: map['avatarInitials'] ?? 'P',
      avatarColorHex: (map['avatarColorHex'] as num?)?.toInt() ?? 0xFF0D2C54,
      photoUrl: map['photoUrl'] as String?,
      services: serviceList,
    );
  }

  ProviderModel copyWith({
    String? id,
    String? name,
    String? businessName,
    String? category,
    String? shortDescription,
    String? bio,
    String? location,
    String? barangay,
    String? city,
    String? municipality,
    String? contactPhone,
    String? contactEmail,
    double? rating,
    int? reviewCount,
    int? experienceYears,
    bool? isAvailable,
    List<String>? badges,
    String? avatarInitials,
    int? avatarColorHex,
    String? photoUrl,
    List<ServiceModel>? services,
  }) {
    return ProviderModel(
      id: id ?? this.id,
      name: name ?? this.name,
      businessName: businessName ?? this.businessName,
      category: category ?? this.category,
      shortDescription: shortDescription ?? this.shortDescription,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      barangay: barangay ?? this.barangay,
      city: city ?? this.city,
      municipality: municipality ?? this.municipality,
      contactPhone: contactPhone ?? this.contactPhone,
      contactEmail: contactEmail ?? this.contactEmail,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      experienceYears: experienceYears ?? this.experienceYears,
      isAvailable: isAvailable ?? this.isAvailable,
      badges: badges ?? this.badges,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      avatarColorHex: avatarColorHex ?? this.avatarColorHex,
      photoUrl: photoUrl ?? this.photoUrl,
      services: services ?? this.services,
    );
  }
}
