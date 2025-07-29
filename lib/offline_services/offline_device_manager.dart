import 'dart:async';
import 'package:flutter/material.dart';
import '../models/api_models.dart';
import '../services/device_approval_storage.dart';
import '../services/connectivity_service.dart';
import '../services/api_service.dart';
import '../utils/device_utils.dart';
import '../services/device_approval_cache_service.dart';
import '../services/order_cache_service.dart';
import '../screens/access_request_screen.dart';
class OfflineDeviceManager {
  // Singleton pattern
  static final OfflineDeviceManager _instance = OfflineDeviceManager._internal();
  
  factory OfflineDeviceManager() {
    return _instance;
  }
  
  OfflineDeviceManager._internal();
  
  final ConnectivityService _connectivityService = ConnectivityService();
  
  // Helper method to sync pending orders before device check
  Future<void> _syncPendingOrdersBeforeDeviceCheck() async {
    try {
      print('OfflineDeviceManager: Checking for pending orders before device validation...');
      
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      if (pendingOrders.isEmpty) {
        print('OfflineDeviceManager: No pending orders found.');
        return;
      }
      
      print('OfflineDeviceManager: Found ${pendingOrders.length} pending orders. Attempting to sync.');
      
      // Check if we're online
      bool isConnected = await _connectivityService.checkConnectivity();
      if (!isConnected) {
        print('OfflineDeviceManager: Device is offline, cannot sync pending orders.');
        return;
      }
      
      print('OfflineDeviceManager: Attempting to sync ${pendingOrders.length} pending orders.');
      
      // Attempt to sync pending orders
      bool syncSuccess = await OrderCacheService.instance.syncPendingOrders();
      
      if (syncSuccess) {
        final remainingOrders = await OrderCacheService.instance.getPendingOrders();
        if (remainingOrders.isEmpty) {
          print('OfflineDeviceManager: All pending orders successfully synced with server.');
        } else {
          print('OfflineDeviceManager: Partially synced orders. ${remainingOrders.length} orders still pending.');
        }
      } else {
        print('OfflineDeviceManager: Failed to sync pending orders with server.');
      }
    } catch (e) {
      print('OfflineDeviceManager: Error syncing pending orders before device check: $e');
    }
  }
  
  // Check device approval status with offline support
  // Update the checkDeviceStatus method in OfflineDeviceManager class
  Future<Map<String, dynamic>> checkDeviceStatus() async {
    try {
      String deviceId = await DeviceUtils.getDeviceId();
      print('OfflineDeviceManager: Checking device status for: $deviceId');
      
      // First check if we have internet connectivity
      bool isConnected = await _connectivityService.checkConnectivity();

      // CRITICAL: Always sync pending orders first before any device approval check
      await _syncPendingOrdersBeforeDeviceCheck();

      // Check for pending orders and sync them first before device approval check
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      if (pendingOrders.isNotEmpty) {
        print('OfflineDeviceManager: Found ${pendingOrders.length} pending orders after initial sync attempt.');
        
        if (isConnected) {
          print('OfflineDeviceManager: Online - attempting final sync of ${pendingOrders.length} pending orders');
          
          // Final attempt to sync pending orders
          bool syncSuccess = await OrderCacheService.instance.syncPendingOrders();
          
          if (syncSuccess) {
            print('OfflineDeviceManager: Successfully synced pending orders. Now checking device approval.');
            // After successful sync, check for any remaining pending orders
            final remainingOrders = await OrderCacheService.instance.getPendingOrders();
            if (remainingOrders.isNotEmpty) {
              print('OfflineDeviceManager: Still have ${remainingOrders.length} pending orders after sync. Allowing temporary access.');
              return {
                'approved': true,
                'deviceId': deviceId,
                'reason': 'pending_orders_partial_sync',
                'pendingOrdersCount': remainingOrders.length,
                'temporaryAccess': true,
                'offline': false,
              };
            }
            // All orders synced successfully, proceed to device approval check
            print('OfflineDeviceManager: All orders synced successfully. Proceeding with device approval check.');
          } else {
            print('OfflineDeviceManager: Failed to sync pending orders. Allowing temporary access to prevent data loss.');
            return {
              'approved': true,
              'deviceId': deviceId,
              'reason': 'pending_orders_sync_failed',
              'pendingOrdersCount': pendingOrders.length,
              'temporaryAccess': true,
              'offline': false,
            };
          }
        } else {
          print('OfflineDeviceManager: Offline - cannot sync ${pendingOrders.length} pending orders. Allowing temporary access.');
          return {
            'approved': true,
            'deviceId': deviceId,
            'reason': 'pending_orders_offline',
            'pendingOrdersCount': pendingOrders.length,
            'temporaryAccess': true,
            'offline': true,
          };
        }
      }
      
      // No pending orders found, proceed directly with device approval check
      print('OfflineDeviceManager: No pending orders found. Proceeding directly with device approval check.');

      // Get stored approval data
      final storedData = await DeviceApprovalCacheService.instance.getDeviceApproval();
      
      // If we're offline, use stored data
      if (!isConnected) {
        print('OfflineDeviceManager: Offline mode - using stored data');
        
        if (storedData != null) {
          if (storedData['isExpired'] == true) {
            print('OfflineDeviceManager: Stored data is expired');
            return {
              'approved': false,
              'deviceId': deviceId,
              'offline': true,
              'expired': true,
              'is_expired': true, // New field as requested
              'message': 'Your device approval has expired. Please connect to the internet to renew.',
              'data': storedData['data'],
              'expiresAt': storedData['expiresAt'],
            };
          } else {
            print('OfflineDeviceManager: Using valid stored data');
            return {
              'approved': storedData['data'].isApproved,
              'deviceId': deviceId,
              'offline': true,
              'expired': false,
              'is_expired': false, // New field as requested
              'message': 'Using offline data',
              'data': storedData['data'],
              'expiresAt': storedData['expiresAt'],
            };
          }
        } else {
          print('OfflineDeviceManager: No stored data available');
          return {
            'approved': false,
            'deviceId': deviceId,
            'offline': true,
            'expired': false,
            'is_expired': false, // New field as requested
            'message': 'No device approval data available offline. Please connect to the internet.',
          };
        }
      }
      
      // If we're online, check if we need to refresh from server
      if (storedData != null && !storedData['isExpired']) {
        // If we have valid data and it's not time to refresh yet, use it
        bool shouldRefresh = await DeviceApprovalCacheService.instance.shouldRefreshFromServer();
        if (!shouldRefresh) {
          print('OfflineDeviceManager: Using cached data (not expired yet)');
          return {
            'approved': storedData['data'].isApproved,
            'deviceId': deviceId,
            'offline': false,
            'expired': false,
            'is_expired': false, // New field as requested
            'message': 'Using cached data',
            'data': storedData['data'],
            'expiresAt': storedData['expiresAt'],
          };
        }
      }
      
      // If we're online and need fresh data, make the API call
      print('OfflineDeviceManager: Fetching fresh data from server');
      DeviceApprovalResponse response = await ApiService.checkDeviceApproval(deviceId);
      
      // Store the response for offline use if it's successful
      if (response.success) {
        await DeviceApprovalCacheService.instance.saveDeviceApproval(response);
        
        // Get the updated data with expiration info
        final updatedData = await DeviceApprovalCacheService.instance.getDeviceApproval();
        
        return {
          'approved': response.isApproved,
          'deviceId': deviceId,
          'offline': false,
          'expired': updatedData?['isExpired'] ?? false,
          'is_expired': updatedData?['isExpired'] ?? false, // New field as requested
          'message': response.message,
          'data': response,
          'expiresAt': updatedData?['expiresAt'],
        };
      }
      
      return {
        'approved': response.isApproved,
        'deviceId': deviceId,
        'offline': false,
        'expired': false,
        'is_expired': false, // New field as requested
        'message': response.message,
        'data': response,
      };
    } catch (e) {
      print('OfflineDeviceManager: Error checking device status: $e');
      return {
        'approved': false,
        'deviceId': await DeviceUtils.getDeviceId(),
        'offline': !_connectivityService.isConnected,
        'error': e.toString(),
        'is_expired': false, // New field as requested
        'message': 'Error checking device status',
      };
    }
  }
  
  // Update the syncDeviceData method in OfflineDeviceManager class
  // Show notification for expired device approval
  void showExpirationNotification(BuildContext context, String message) {
    if (!context.mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Register',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to device registration screen safely
            if (context.mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => AccessRequestScreen()),
              );
            }
          },
        ),
      ),
    );
  }
  
  // Sync device data with server
  Future<bool> syncDeviceData({bool forceRefresh = false}) async {
    try {
      if (!_connectivityService.isConnected) {
        print('OfflineDeviceManager: Cannot sync - offline');
        return false;
      }
      
      String deviceId = await DeviceUtils.getDeviceId();
      print('OfflineDeviceManager: Syncing device data with server' + (forceRefresh ? ' (forced)' : ''));
      DeviceApprovalResponse response = await ApiService.checkDeviceApproval(deviceId, forceRefresh: forceRefresh);
      
      // Check if the device was not found (404 response)
      if (!response.success && response.message.contains('not found')) {
        print('OfflineDeviceManager: Device not found on server, clearing local data');
        await DeviceApprovalStorage.clearDeviceApproval();
        return false;
      }
      
      if (response.success) {
        await DeviceApprovalStorage.saveDeviceApproval(response);
        // Log the stored data after saving
        await DeviceApprovalStorage.logStoredData();
        print('OfflineDeviceManager: Device data synced successfully');
        return true;
      } else {
        print('OfflineDeviceManager: Sync failed - ${response.message}');
        return false;
      }
    } catch (e) {
      print('OfflineDeviceManager: Error syncing device data: $e');
      return false;
    }
  }
}