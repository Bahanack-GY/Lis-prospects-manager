class Prospect {
  final String name;
  final String profession;
  final String phoneNumber;
  final String email;
  final String country;
  final String city;
  final String
  interests; // Stored as comma-separated string for SQLite simplicity
  final String? status; // 'new', 'called', 'converted', 'rejected'

  Prospect({
    required this.name,
    required this.profession,
    required this.phoneNumber,
    required this.email,
    required this.country,
    required this.city,
    required this.interests,
    this.status = 'new',
  });

  Prospect copyWith({
    String? name,
    String? profession,
    String? phoneNumber,
    String? email,
    String? country,
    String? city,
    String? interests,
    String? status,
  }) {
    return Prospect(
      name: name ?? this.name,
      profession: profession ?? this.profession,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      country: country ?? this.country,
      city: city ?? this.city,
      interests: interests ?? this.interests,
      status: status ?? this.status,
    );
  }

  // Factory constructor to create a Prospect from JSON
  factory Prospect.fromJson(Map<String, dynamic> json) {
    // Handle interests list conversion to string
    String interestsStr = '';
    if (json['interests'] != null && json['interests'] is List) {
      interestsStr = (json['interests'] as List).join(', ');
    }

    return Prospect(
      name: json['name']?.toString() ?? 'Unknown',
      profession: json['profession']?.toString() ?? 'Unknown',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      interests: interestsStr,
      status: json['status']?.toString() ?? 'new',
    );
  }

  // Convert Prospect to Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'profession': profession,
      'phoneNumber': phoneNumber,
      'email': email,
      'country': country,
      'city': city,
      'interests': interests,
      'status': status,
    };
  }

  // Create Prospect from Map (SQLite)
  factory Prospect.fromMap(Map<String, dynamic> map) {
    return Prospect(
      name: map['name'] ?? '',
      profession: map['profession'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      email: map['email'] ?? '',
      country: map['country'] ?? '',
      city: map['city'] ?? '',
      interests: map['interests'] ?? '',
      status: map['status'] ?? 'new',
    );
  }
}
