import 'dart:async';
import 'package:flutter/material.dart';
import '../models/api_models.dart';
import '../services/device_approval_storage.dart';
import '../services/connectivity_service.dart';
import '../services/api_service.dart';
import '../utils/device_utils.dart';
import '../services/device_approval_cache_service.dart';
class OfflineDeviceManager {
  // Singleton pattern
  static final OfflineDeviceManager _instance = OfflineDeviceManager._internal();
  
  factory OfflineDeviceManager() {
    return _instance;
  }
  
  OfflineDeviceManager._internal();
  
  final ConnectivityService _connectivityService = ConnectivityService();
  
  // Check device approval status with offline support
  // Update the checkDeviceStatus method in OfflineDeviceManager class
  Future<Map<String, dynamic>> checkDeviceStatus() async {
    try {
      String deviceId = await DeviceUtils.getDeviceId();
      print('OfflineDeviceManager: Checking device status for: $deviceId');
      
      // First check if we have internet connectivity
      bool isConnected = await _connectivityService.checkConnectivity();
      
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Register',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to device registration screen
            Navigator.pushNamed(context, '/access_request');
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