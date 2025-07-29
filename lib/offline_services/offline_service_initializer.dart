import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import '../services/device_approval_storage.dart';
import 'offline_device_manager.dart';
import '../screens/access_request_screen.dart';
import '../services/product_cache_service.dart';
import '../services/order_cache_service.dart';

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
    
    // Initialize OrderCacheService
    await OrderCacheService.instance.init();
    print('OfflineServiceInitializer: Order cache service initialized');
  }
  
  // Check device status on app startup with pending orders consideration
  Future<Map<String, dynamic>> checkDeviceOnStartup(BuildContext context) async {
    final result = await _deviceManager.checkDeviceStatus();
    
    // If device approval is expired, check for pending orders before showing notification
    if (result['expired'] == true) {
      try {
        // Check for pending orders first
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        
        if (pendingOrders.isNotEmpty) {
          print('OfflineServiceInitializer: Device expired but has ${pendingOrders.length} pending orders. Skipping registration screen.');
          // Don't show registration screen or expiration notification
          // Let the user continue with pending orders
          return {
            ...result,
            'allowedDueToPendingOrders': true,
            'pendingOrdersCount': pendingOrders.length,
          };
        }
        
        // No pending orders, safe to show expiration notification and redirect
        print('OfflineServiceInitializer: Device expired and no pending orders. Showing registration screen.');
        _deviceManager.showExpirationNotification(
          context, 
          'Your device approval has expired. Please register again.'
        );
        
        // Navigate to registration page
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            );
          }
        });
      } catch (e) {
        print('OfflineServiceInitializer: Error checking pending orders: $e');
        // On error, don't redirect to be safe
      }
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
      
      // Sync pending orders when connectivity is restored
      print('OfflineServiceInitializer: Syncing pending orders after connectivity restored');
      await OrderCacheService.instance.syncPendingOrders();
    }
  }
}