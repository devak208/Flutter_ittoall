import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/api_models.dart';

class DeviceApprovalStorage {
  static const String _keyDeviceApproval = 'device_approval_data';
  static const String _keyLastChecked = 'device_approval_last_checked';
  static const Duration _defaultExpirationDuration = Duration(days: 7); // Default expiration time
  static const Duration _refreshInterval = Duration(hours: 1); // Force refresh at least every hour
  
  // Save device approval data to local storage
  static Future<void> saveDeviceApproval(DeviceApprovalResponse approvalData, {Duration? expirationDuration}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Use the expiresAt from the response if available, otherwise calculate a new one
      final DateTime expiresAt = approvalData.expiresAt ?? 
          DateTime.now().add(expirationDuration ?? _defaultExpirationDuration);
      
      // Create a map with the approval data and additional fields
      final Map<String, dynamic> dataToStore = {
        'success': approvalData.success,
        'androidId': approvalData.androidId,
        'isApproved': approvalData.isApproved,
        'message': approvalData.message,
        'timestamp': DateTime.now().toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
      };
      
      // Save as JSON string
      await prefs.setString(_keyDeviceApproval, jsonEncode(dataToStore));
      await prefs.setString(_keyLastChecked, DateTime.now().toIso8601String());
      
      print('Device approval data saved to local storage');
    } catch (e) {
      print('Error saving device approval data: $e');
    }
  }
  
  // Get device approval data from local storage
  static Future<Map<String, dynamic>?> getDeviceApproval() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? storedData = prefs.getString(_keyDeviceApproval);
      
      if (storedData == null) {
        print('No stored device approval data found');
        return null;
      }
      
      final Map<String, dynamic> approvalData = jsonDecode(storedData);
      final DateTime expiresAt = DateTime.parse(approvalData['expiresAt']);
      
      // Check if data is expired
      if (DateTime.now().isAfter(expiresAt)) {
        print('Stored device approval data is expired');
        return {
          'isExpired': true,
          'data': DeviceApprovalResponse(
            success: approvalData['success'],
            androidId: approvalData['androidId'],
            isApproved: approvalData['isApproved'],
            message: approvalData['message'],
          ),
        };
      }
      
      print('Retrieved valid device approval data from storage');
      return {
        'isExpired': false,
        'data': DeviceApprovalResponse(
          success: approvalData['success'],
          androidId: approvalData['androidId'],
          isApproved: approvalData['isApproved'],
          message: approvalData['message'],
        ),
        'expiresAt': expiresAt,
      };
    } catch (e) {
      print('Error retrieving device approval data: $e');
      return null;
    }
  }
  
  // Clear stored device approval data
  static Future<void> clearDeviceApproval() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyDeviceApproval);
      await prefs.remove(_keyLastChecked);
      print('Device approval data cleared from storage');
    } catch (e) {
      print('Error clearing device approval data: $e');
    }
  }
  
  // Check if we need to refresh the data from server
  static Future<bool> shouldRefreshFromServer({bool forceRefresh = false}) async {
    try {
      // If force refresh is requested, always return true
      if (forceRefresh) {
        return true;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final String? lastCheckedStr = prefs.getString(_keyLastChecked);
      
      // If we've never checked before, we should refresh
      if (lastCheckedStr == null) {
        return true;
      }
      
      // Check if it's been more than _refreshInterval since we last checked
      final DateTime lastChecked = DateTime.parse(lastCheckedStr);
      final bool shouldRefresh = DateTime.now().difference(lastChecked) > _refreshInterval;
      
      if (shouldRefresh) {
        print('Last server check was more than ${_refreshInterval.inHours} hour(s) ago, refreshing');
      }
      
      final approvalData = await getDeviceApproval();
      
      // If no data or data is expired, we should refresh
      if (approvalData == null || approvalData['isExpired'] == true) {
        return true;
      }
      
      return shouldRefresh;
    } catch (e) {
      print('Error checking if should refresh from server: $e');
      return true; // Default to refresh on error
    }
  }
  
  // Log the current approval data (for debugging)
  static Future<void> logStoredData() async {
    final data = await getDeviceApproval();
    if (data == null) {
      print('APPROVAL DATA: No stored approval data');
      return;
    }
    
    final DeviceApprovalResponse approval = data['data'];
    final bool isExpired = data['isExpired'] ?? false;
    final DateTime? expiresAt = data['expiresAt'];
    
    print('APPROVAL DATA: ===================================');
    print('APPROVAL DATA: Device ID: ${approval.androidId}');
    print('APPROVAL DATA: Is Approved: ${approval.isApproved}');
    print('APPROVAL DATA: Is Expired: $isExpired');
    if (expiresAt != null) {
      final Duration remaining = expiresAt.difference(DateTime.now());
      print('APPROVAL DATA: Expires At: ${expiresAt.toString()}');
      print('APPROVAL DATA: Time Remaining: ${remaining.inDays}d ${remaining.inHours % 24}h ${remaining.inMinutes % 60}m');
    }
    print('APPROVAL DATA: Message: ${approval.message}');
    print('APPROVAL DATA: ===================================');
  }
}