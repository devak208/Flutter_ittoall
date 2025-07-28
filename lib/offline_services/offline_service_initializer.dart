import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../services/device_approval_storage.dart';
import 'offline_device_manager.dart';
import '../screens/access_request_screen.dart';
// Add this import
import '../services/product_cache_service.dart';

class OfflineServiceInitializer {
  static final OfflineServiceInitializer _instance = OfflineServiceInitializer._internal();
  
  factory OfflineServiceInitializer() {
    return _instance;
  }
  
  OfflineServiceInitializer._internal();
  
  final ConnectivityService _connectivityService = ConnectivityService();
  final OfflineDeviceManager _deviceManager = OfflineDeviceManager();
  
  // Initialize all offline services
  Future<void> initialize() async {
    await _connectivityService.initialize();
    print('OfflineServiceInitializer: Connectivity service initialized');
  }
  
  // Check device status on app startup
  Future<Map<String, dynamic>> checkDeviceOnStartup(BuildContext context) async {
    final result = await _deviceManager.checkDeviceStatus();
    
    // If device approval is expired, show notification
    if (result['expired'] == true) {
      _deviceManager.showExpirationNotification(
        context, 
        'Your device approval has expired. Please register again.'
      );
      
      // Navigate to registration page
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        );
      });
    }
    
    return result;
  }
  
  // Sync data when online
  Future<void> syncDataWhenOnline() async {
    if (_connectivityService.isConnected) {
      print('OfflineServiceInitializer: Online connection detected, forcing device data sync');
      await _deviceManager.syncDeviceData(forceRefresh: true);
      
      // Also sync products when connectivity is restored
      print('OfflineServiceInitializer: Syncing products after connectivity restored');
      await ProductCacheService.instance.syncProducts();
    }
  }
}