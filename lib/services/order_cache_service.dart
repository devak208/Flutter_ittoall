import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import '../models/cached_order.dart';
import '../models/order_models.dart';
import 'order_service.dart';
import 'connectivity_service.dart';

class OrderCacheService {
  static const String _boxName = 'orders';
  static const String _lastSyncKey = 'last_sync';
  static Box<CachedOrder>? _orderBox;
  static Box? _metaBox;
  
  static OrderCacheService? _instance;
  
  // Add sync protection
  static bool _isSyncing = false;
  static DateTime? _lastSyncAttempt;
  
  OrderCacheService._();
  
  static OrderCacheService get instance {
    _instance ??= OrderCacheService._();
    return _instance!;
  }

  /// Initialize Hive and open the order cache box
  Future<void> init() async {
    if (_orderBox?.isOpen == true) return;
    
    await Hive.initFlutter();
    
    // Register the adapters if not already registered
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(CachedOrderAdapter());
    }
    
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(HiveOrderItemDataAdapter());
    }
    
    _orderBox = await Hive.openBox<CachedOrder>(_boxName);
    _metaBox = await Hive.openBox('order_meta');
  }

  /// Save an order to local storage when offline
  Future<bool> saveOrderOffline({
    required String phoneNumber,
    required List<OrderItemData> items,
    required String orderNumber,
    required double totalAmount,
    String? userId,
  }) async {
    try {
      await init();
      
      final now = DateTime.now();
      
      // Convert OrderItemData to HiveOrderItemData
      final List<HiveOrderItemData> hiveItems = items.map((item) => 
        HiveOrderItemData.fromOrderItemData(item)
      ).toList();
      
      final cachedOrder = CachedOrder(
        orderNumber: orderNumber,
        userId: userId,
        phoneNumber: phoneNumber,
        totalAmount: totalAmount,
        createdAt: now,
        items: hiveItems,  // Use the converted items
        isSynced: false,
        syncStatus: "pending",
      );
      
      // Save to Hive box using orderNumber as key
      await _orderBox?.put(orderNumber, cachedOrder);
      
      // Update last sync timestamp
      await _metaBox?.put(_lastSyncKey, now.millisecondsSinceEpoch);
      
      print('Order saved to local cache: $orderNumber');
      return true;
    } catch (e) {
      print('Error saving order to local cache: $e');
      return false;
    }
  }

  /// Get all pending (unsynchronized) orders
  Future<List<CachedOrder>> getPendingOrders() async {
    try {
      await init();
      
      final List<CachedOrder> pendingOrders = [];
      
      _orderBox?.values.forEach((order) {
        if (order.syncStatus == "pending") {
          pendingOrders.add(order);
        }
      });
      
      return pendingOrders;
    } catch (e) {
      print('Error getting pending orders: $e');
      return [];
    }
  }

  /// Get all cached orders (both synced and pending)
  Future<List<OrderHistoryData>> getAllCachedOrders() async {
    try {
      await init();
      
      final List<OrderHistoryData> orders = [];
      
      _orderBox?.values.forEach((order) {
        orders.add(order.toOrderHistoryData());
      });
      
      // Sort by creation date (newest first)
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return orders;
    } catch (e) {
      print('Error getting all cached orders: $e');
      return [];
    }
  }

  /// Synchronize pending orders with the server
  /// Returns true if all orders were successfully synced
  Future<bool> syncPendingOrders({BuildContext? context}) async {
    try {
      await init();
      
      // Prevent concurrent sync operations
      if (_isSyncing) {
        print('Sync already in progress, skipping duplicate call');
        return false;
      }
      
      // Rate limiting: prevent sync calls within 5 seconds
      final now = DateTime.now();
      if (_lastSyncAttempt != null && now.difference(_lastSyncAttempt!).inSeconds < 5) {
        print('Sync rate limited: Last attempt was ${now.difference(_lastSyncAttempt!).inSeconds} seconds ago');
        return false;
      }
      
      _isSyncing = true;
      _lastSyncAttempt = now;
      
      // Check connectivity
      final connectivityService = ConnectivityService();
      final isConnected = await connectivityService.checkConnectivity();
      
      if (!isConnected) {
        print('Cannot sync orders: No internet connection');
        _isSyncing = false;
        return false;
      }
      
      // Show syncing notification if context is provided
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                SizedBox(width: 16),
                Text('Syncing orders...', style: TextStyle(color: Colors.white)),
              ],
            ),
            backgroundColor: Colors.blue[700],
            duration: Duration(seconds: 30), // Long duration as sync might take time
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            margin: EdgeInsets.all(16),
          ),
        );
      }
      
      final failedOrders = _orderBox?.values.where((order) => order.syncStatus == "failed").toList() ?? [];
      
      // Get pending orders that need to be synced
      final pendingOrders = await getPendingOrders();

      if (failedOrders.isEmpty) {
        print('No failed orders to retry syncing');
        
        if (pendingOrders.isEmpty) {
          print('No pending orders to sync');
          
          // Dismiss the syncing notification if context is provided
          if (context != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'No pending or failed orders to sync',
                  style: TextStyle(color: Colors.white),
                ),
                backgroundColor: Colors.green[700],
                duration: Duration(seconds: 3),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                margin: EdgeInsets.all(16),
              ),
            );
          }
          
          return true;
        }
      }
      
      int successCount = 0;
      int failureCount = 0;
      
// Process each failed order
      for (final order in failedOrders) {
        try {
          // Convert to OrderRequest and send to server
          final orderRequest = order.toOrderRequest();
          
          final response = await OrderService.createOrderOnServer(
            phoneNumber: order.phoneNumber,
            items: order.items.map((item) => OrderItem(
              productId: item.productId,
              quantity: item.quantity,
            )).toList(),
            orderNumber: order.orderNumber,
          );
          
          if (response.success) {
            // Update order status to synced
            final updatedOrder = order.copyWithSyncStatus("synced");
            await _orderBox?.put(order.orderNumber, updatedOrder);
            successCount++;
          } else {
            // Keep status failed
            failureCount++;
          }
        } catch (e) {
          print('Error syncing order order.orderNumber}: $e');
          failureCount++;
        }
      }

      // Proceed to sync pending orders that haven't been attempted yet
      if (failedOrders.isEmpty || successCount > 0) {
        for (final order in pendingOrders) {
          try {
            // Convert to OrderRequest and send to server
            final orderRequest = order.toOrderRequest();
            
            final response = await OrderService.createOrderOnServer(
              phoneNumber: order.phoneNumber,
              items: order.items.map((item) => OrderItem(
                productId: item.productId,
                quantity: item.quantity,
              )).toList(),
              orderNumber: order.orderNumber,
            );
            
            if (response.success) {
              // Update order status to synced
              final updatedOrder = order.copyWithSyncStatus("synced");
              await _orderBox?.put(order.orderNumber, updatedOrder);
              successCount++;
            } else {
              // Update order status to failed
              final updatedOrder = order.copyWithSyncStatus("failed");
              await _orderBox?.put(order.orderNumber, updatedOrder);
              failureCount++;
            }
          } catch (e) {
            print('Error syncing order order.orderNumber}: $e');
            failureCount++;
          }
        }
      }
      
      // Update last sync timestamp
      await _metaBox?.put(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
      
      // Dismiss the syncing notification and show success if context is provided
      if (context != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        
        String message;
        Color backgroundColor;
        
        if (successCount > 0 && failureCount == 0) {
          message = 'All $successCount order(s) synced successfully!';
          backgroundColor = Colors.green[700]!;
        } else if (successCount > 0 && failureCount > 0) {
          message = '$successCount order(s) synced, $failureCount failed';
          backgroundColor = Colors.orange[700]!;
        } else if (failureCount > 0) {
          message = 'Failed to sync $failureCount order(s)';
          backgroundColor = Colors.red[700]!;
        } else {
          message = 'No orders needed syncing';
          backgroundColor = Colors.blue[700]!;
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: backgroundColor,
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            margin: EdgeInsets.all(16),
          ),
        );
      }
      
      // Return true only if ALL orders were successfully synced
      final totalOrders = pendingOrders.length + failedOrders.length;
      return totalOrders > 0 && failureCount == 0;
    } catch (e) {
      print('Error syncing pending orders: $e');
      
      // Dismiss the syncing notification and show error if context is provided
      if (context != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error syncing orders: ${e.toString()}',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[700],
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            margin: EdgeInsets.all(16),
          ),
        );
      }
      
      return false;
    } finally {
      // Always reset the sync flag
      _isSyncing = false;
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

  /// Close the cache
  Future<void> close() async {
    await _orderBox?.close();
    await _metaBox?.close();
  }
  
  /// Save an order from the server to local cache (already synced)
  Future<bool> saveServerOrderToCache(OrderHistoryData serverOrder) async {
    try {
      await init();
      
      // Convert OrderItemData to HiveOrderItemData
      final List<HiveOrderItemData> hiveItems = serverOrder.items.map((item) => 
        HiveOrderItemData.fromOrderItemData(item)
      ).toList();
      
      final cachedOrder = CachedOrder(
        orderNumber: serverOrder.orderNumber,
        userId: serverOrder.userId.toString(),
        phoneNumber: serverOrder.phoneNumber,
        totalAmount: serverOrder.totalAmount,
        createdAt: serverOrder.createdAt,
        items: hiveItems,
        isSynced: true,  // Mark as synced since it came from server
        syncStatus: "synced",
      );
      
      // Save to Hive box using orderNumber as key
      await _orderBox?.put(serverOrder.orderNumber, cachedOrder);
      
      return true;
    } catch (e) {
      print('Error saving server order to cache: $e');
      return false;
    }
  }
}