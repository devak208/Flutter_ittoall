class DeviceApprovalResponse {
  final bool success;
  final String androidId;
  final bool isApproved;
  final String message;

  DeviceApprovalResponse({
    required this.success,
    required this.androidId,
    required this.isApproved,
    required this.message,
  });

  factory DeviceApprovalResponse.fromJson(Map<String, dynamic> json) {
    return DeviceApprovalResponse(
      success: json['success'] ?? false,
      androidId: json['androidId'] ?? '',
      isApproved: json['isApproved'] ?? false,
      message: json['message'] ?? '',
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
    return DeviceRegistrationResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: json['data'] != null 
          ? DeviceRegistrationData.fromJson(json['data']) 
          : null,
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
