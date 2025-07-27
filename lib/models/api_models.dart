class DeviceApprovalResponse {
  final bool success;
  final String androidId;
  final bool isApproved;
  final String message;
  final DateTime? expiresAt; // Add this field

  DeviceApprovalResponse({
    required this.success,
    required this.androidId,
    required this.isApproved,
    required this.message,
    this.expiresAt, // Add this parameter
  });

  factory DeviceApprovalResponse.fromJson(Map<String, dynamic> json) {
    return DeviceApprovalResponse(
      success: json['success'] ?? false,
      androidId: json['androidId'] ?? '',
      isApproved: json['isApproved'] ?? false,
      message: json['message'] ?? '',
      expiresAt: json['expiresAt'] != null ? DateTime.parse(json['expiresAt']) : null, // Parse the expiresAt field
    );
  }
}

class DeviceRegistrationResponse {
  final bool success;
  final String message;
  final DeviceRegistrationData? data;

  DeviceRegistrationResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory DeviceRegistrationResponse.fromJson(Map<String, dynamic> json) {
    // If the response contains a 'token', we consider it a success.
    final bool isSuccess = json.containsKey('token') && json['token'] != null;
    
    return DeviceRegistrationResponse(
      success: isSuccess,
      message: json['message'] ?? (isSuccess ? 'Registration successful' : 'Registration failed'),
      data: json['user'] != null 
          ? DeviceRegistrationData.fromJson(json['user']) 
          : (json['data'] != null ? DeviceRegistrationData.fromJson(json['data']) : null),
    );
  }
}

class DeviceRegistrationData {
  final String? id;
  final String? email;
  final String? androidId;
  final String? status;
  final DateTime? createdAt;

  DeviceRegistrationData({
    this.id,
    this.email,
    this.androidId,
    this.status,
    this.createdAt,
  });

  factory DeviceRegistrationData.fromJson(Map<String, dynamic> json) {
    return DeviceRegistrationData(
      id: json['id']?.toString(),
      email: json['email']?.toString(),
      androidId: json['androidId']?.toString(),
      status: json['status']?.toString(),
      createdAt: json['createdAt'] != null 
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
