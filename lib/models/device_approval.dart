import 'package:hive/hive.dart';

part 'device_approval.g.dart';

@HiveType(typeId: 1) // Using typeId 1 since Product is using 0
class DeviceApproval {
  @HiveField(0)
  final bool success;
  
  @HiveField(1)
  final String androidId;
  
  @HiveField(2)
  final bool isApproved;
  
  @HiveField(3)
  final String message;
  
  @HiveField(4)
  final DateTime timestamp;
  
  @HiveField(5)
  final DateTime expiresAt;
  
  @HiveField(6)
  final bool isExpired; // New field as requested

  DeviceApproval({
    required this.success,
    required this.androidId,
    required this.isApproved,
    required this.message,
    required this.timestamp,
    required this.expiresAt,
    this.isExpired = false,
  });

  factory DeviceApproval.fromResponse(Map<String, dynamic> json, {DateTime? expiresAt}) {
    final now = DateTime.now();
    final expiration = expiresAt ?? now.add(Duration(days: 7));
    
    return DeviceApproval(
      success: json['success'] ?? false,
      androidId: json['androidId'] ?? '',
      isApproved: json['isApproved'] ?? false,
      message: json['message'] ?? '',
      timestamp: now,
      expiresAt: expiration,
      isExpired: now.isAfter(expiration),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'androidId': androidId,
      'isApproved': isApproved,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'isExpired': isExpired,
    };
  }
  
  // Create a copy with updated expiration status
  DeviceApproval copyWithUpdatedExpiration() {
    final now = DateTime.now();
    final isNowExpired = now.isAfter(expiresAt);
    
    if (isNowExpired == isExpired) {
      return this; // No change needed
    }
    
    return DeviceApproval(
      success: success,
      androidId: androidId,
      isApproved: isApproved,
      message: message,
      timestamp: timestamp,
      expiresAt: expiresAt,
      isExpired: isNowExpired,
    );
  }
}