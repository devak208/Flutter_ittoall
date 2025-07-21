class User {
  final String id;
  final String email;
  final String name;
  final bool emailVerified;
  final String role;
  final String? image;
  final DateTime createdAt;

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.emailVerified,
    required this.role,
    this.image,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'].toString(), // Convert int to String
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      emailVerified: json['emailVerified'] ?? false,
      role: json['role'] ?? 'user',
      image: json['image'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'emailVerified': emailVerified,
      'role': role,
      'image': image,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class Session {
  final String id;
  final String userId;
  final DateTime expiresAt;
  final String token;

  Session({
    required this.id,
    required this.userId,
    required this.expiresAt,
    required this.token,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      expiresAt: DateTime.parse(json['expiresAt'] ?? DateTime.now().toIso8601String()),
      token: json['token'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'expiresAt': expiresAt.toIso8601String(),
      'token': token,
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class AuthResponse {
  final bool success;
  final User? user;
  final Session? session;
  final String? error;
  final String? code;

  AuthResponse({
    required this.success,
    this.user,
    this.session,
    this.error,
    this.code,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    // Check if it's an error response
    if (json.containsKey('error') || json.containsKey('message')) {
      return AuthResponse(
        success: false,
        error: json['message'] ?? json['error'] ?? 'Unknown error',
        code: json['code'] ?? 'UNKNOWN_ERROR',
      );
    }
    
    // Success response - handle the actual backend format
    Session? session;
    if (json['token'] != null) {
      // Create session from direct token (your actual backend format)
      session = Session(
        id: 'session_${DateTime.now().millisecondsSinceEpoch}',
        userId: json['user']?['id'] ?? '',
        token: json['token'],
        expiresAt: DateTime.now().add(Duration(days: 30)), // Default 30 days
      );
    }
    
    return AuthResponse(
      success: json['token'] != null && json['user'] != null, // Success if both exist
      user: json['user'] != null ? User.fromJson(json['user']) : null,
      session: session,
    );
  }
}

class AuthError {
  final String error;
  final String code;

  AuthError({
    required this.error,
    required this.code,
  });

  factory AuthError.fromJson(Map<String, dynamic> json) {
    return AuthError(
      error: json['error'] ?? 'Unknown error',
      code: json['code'] ?? 'UNKNOWN_ERROR',
    );
  }
}
