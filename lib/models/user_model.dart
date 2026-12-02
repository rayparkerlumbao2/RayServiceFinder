enum UserRole {
  resident,
  provider,
  admin,
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? address;
  final String? barangay;
  final String? city;
  final String? municipality;
  final String? avatarInitials;
  final String? photoUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.address,
    this.barangay,
    this.city,
    this.municipality,
    this.avatarInitials,
    this.photoUrl,
  });

  bool get isProvider => role == UserRole.provider;
  bool get isResident => role == UserRole.resident;
  bool get isAdmin => role == UserRole.admin;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role.name,
      'address': address ?? '',
      'barangay': barangay ?? '',
      'city': city ?? '',
      'municipality': municipality ?? '',
      'avatarInitials': avatarInitials ?? '',
      'photoUrl': photoUrl ?? '',
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    UserRole parsedRole = UserRole.resident;
    final roleStr = (map['role'] ?? '').toString().toLowerCase();
    if (roleStr == 'admin') {
      parsedRole = UserRole.admin;
    } else if (roleStr == 'provider') {
      parsedRole = UserRole.provider;
    }

    return UserModel(
      id: docId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      role: parsedRole,
      address: map['address'] as String?,
      barangay: map['barangay'] as String?,
      city: map['city'] as String?,
      municipality: map['municipality'] as String?,
      avatarInitials: map['avatarInitials'] as String?,
      photoUrl: map['photoUrl'] as String?,
    );
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    UserRole? role,
    String? address,
    String? barangay,
    String? city,
    String? municipality,
    String? avatarInitials,
    String? photoUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      address: address ?? this.address,
      barangay: barangay ?? this.barangay,
      city: city ?? this.city,
      municipality: municipality ?? this.municipality,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
