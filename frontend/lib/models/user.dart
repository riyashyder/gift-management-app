class User {
  final String id;
  final String name;
  final String phone;
  final String role; // guest, host, admin
  final String? createdAt;

  User({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      role: json['role'] ?? 'guest',
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'role': role,
      'created_at': createdAt,
    };
  }

  bool get isGuest => role == 'guest';
  bool get isHost => role == 'host';
  bool get isAdmin => role == 'admin';
}
