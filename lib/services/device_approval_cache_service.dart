import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/device_approval.dart';
import '../models/api_models.dart';
import '../utils/device_utils.dart';
import 'api_service.dart';
import 'order_cache_service.dart';

class DeviceApprovalCacheService {
  static const String _boxName = 'device_approval';
  static const String _metaBoxName = 'device_approval_meta';
  static const String _lastSyncKey = 'last_sync';
  static Box<DeviceApproval>? _approvalBox;
  static Box? _metaBox;
  
  static DeviceApprovalCacheService? _instance;
  
  DeviceApprovalCacheService._();
  
  static DeviceApprovalCacheService get instance {
    _instance ??= DeviceApprovalCacheService._();
    return _instance!;
  }
  
  /// Initialize Hive and open the device approval cache box
  Future<void> init() async {
    if (_approvalBox?.isOpen == true) return;
    
    await Hive.initFlutter();
    
    // Register the DeviceApproval adapter if not already registered
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(DeviceApprovalAdapter());
    }
    
    _approvalBox = await Hive.openBox<DeviceApproval>(_boxName);
    _metaBox = await Hive.openBox(_metaBoxName);
  }
  
  /// Save device approval data to Hive
  Future<void> saveDeviceApproval(DeviceApprovalResponse response, {Duration? expirationDuration}) async {
    try {
      await init();
      
      final now = DateTime.now();
      // Use the expiresAt from the response if available, otherwise use the default
      final expiresAt = response.expiresAt ?? now.add(expirationDuration ?? Duration(days: 7));
      
      final deviceApproval = DeviceApproval(
        success: response.success,
        androidId: response.androidId,
        isApproved: response.isApproved,
        message: response.message,
        timestamp: now,
        expiresAt: expiresAt,
        isExpired: false, // New device approval is not expired
      );
      
      // Save to Hive box using androidId as key
      await _approvalBox?.put(response.androidId, deviceApproval);
      
      // Update last sync timestamp
      await _metaBox?.put(_lastSyncKey, now.millisecondsSinceEpoch);
      
      print('Device approval data saved to Hive cache');
    } catch (e) {
      print('Error saving device approval data to Hive: $e');
    }
  }
  
  /// Get device approval data from Hive
  Future<Map<String, dynamic>?> getDeviceApproval() async {
    try {
      await init();
      
      final String deviceId = await DeviceUtils.getDeviceId();
      final DeviceApproval? approval = _approvalBox?.get(deviceId);
      
      if (approval == null) {
        print('No stored device approval data found in Hive');
        return null;
      }
      
      // Check if data is expired and update the isExpired field if needed
      final now = DateTime.now();
      final bool isCurrentlyExpired = now.isAfter(approval.expiresAt);
      
      // If expiration status has changed, update it in the database
      if (isCurrentlyExpired != approval.isExpired) {
        final updatedApproval = approval.copyWithUpdatedExpiration();
        await _approvalBox?.put(deviceId, updatedApproval);
        
        print('Updated device approval expiration status: $isCurrentlyExpired');
        
        return {
          'isExpired': isCurrentlyExpired,
          'data': DeviceApprovalResponse(
            success: approval.success,
            androidId: approval.androidId,
            isApproved: approval.isApproved,
            message: approval.message,
          ),
          'expiresAt': approval.expiresAt,
        };
      }
      
      print('Retrieved device approval data from Hive cache');
      return {
        'isExpired': approval.isExpired,
        'data': DeviceApprovalResponse(
          success: approval.success,
          androidId: approval.androidId,
          isApproved: approval.isApproved,
          message: approval.message,
        ),
        'expiresAt': approval.expiresAt,
      };
    } catch (e) {
      print('Error retrieving device approval data from Hive: $e');
      return null;
    }
  }
  
  /// Clear stored device approval data
  Future<void> clearDeviceApproval() async {
    try {
      await init();
      
      final String deviceId = await DeviceUtils.getDeviceId();
      await _approvalBox?.delete(deviceId);
      print('Device approval data cleared from Hive cache');
    } catch (e) {
      print('Error clearing device approval data from Hive: $e');
    }
  }
  
  /// Check if we need to refresh the data from server
  Future<bool> shouldRefreshFromServer({bool forceRefresh = false}) async {
    try {
      await init();
      
      // If force refresh is requested, always return true
      if (forceRefresh) {
        return true;
      }
      
      final lastSyncTimestamp = _metaBox?.get(_lastSyncKey);
      
      // If we've never synced before, we should refresh
      if (lastSyncTimestamp == null) {
        return true;
      }
      
      // Check if it's been more than refresh interval since we last checked
      final lastSyncTime = DateTime.fromMillisecondsSinceEpoch(lastSyncTimestamp);
      final refreshHours = int.tryParse(dotenv.env['DEVICE_APPROVAL_REFRESH_HOURS'] ?? '') ?? 1; // Default to 1 hour
      final shouldRefresh = DateTime.now().difference(lastSyncTime).inHours >= refreshHours;
      
      if (shouldRefresh) {
        print('Last server check was more than $refreshHours hour(s) ago, refreshing');
      }
      
      // Get current approval data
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
  
  /// Sync device approval data with server
  /// Enhanced to handle expiration with pending orders check
  Future<bool> syncDeviceApproval({bool forceRefresh = false}) async {
    try {
      await init();
      
      final String deviceId = await DeviceUtils.getDeviceId();
      print('Syncing device approval data with server' + (forceRefresh ? ' (forced)' : ''));
      
      DeviceApprovalResponse response = await ApiService.checkDeviceApproval(deviceId, forceRefresh: forceRefresh);
      
      // Check if the device was not found (404 response)
      if (!response.success && response.message.contains('not found')) {
        print('Device not found on server');
        
        // Before clearing data, check for pending orders
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        if (pendingOrders.isNotEmpty) {
          print('Device not found but has ${pendingOrders.length} pending orders. Keeping data until orders are synced.');
          return false;
        }
        
        print('No pending orders. Clearing device approval data.');
        await clearDeviceApproval();
        return false;
      }
      
      if (response.success) {
        await saveDeviceApproval(response);
        // Log the stored data after saving
        await logStoredData();
        print('Device approval data synced successfully');
        return true;
      } else {
        print('Sync failed - ${response.message}');
        return false;
      }
    } catch (e) {
      print('Error syncing device approval data: $e');
      return false;
    }
  }
  
  /// Get last sync timestamp
  DateTime? get lastSync {
    final timestamp = _metaBox?.get(_lastSyncKey);
    if (timestamp != null) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    return null;
  }
  
  /// Log the current approval data (for debugging)
  Future<void> logStoredData() async {
    try {
      await init();
      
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
    } catch (e) {
      print('Error logging stored data: $e');
    }
  }
  
  /// Close the cache
  Future<void> close() async {
    await _approvalBox?.close();
    await _metaBox?.close();
  }
}