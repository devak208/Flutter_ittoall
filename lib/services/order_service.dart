import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // Add this import for debugPrint
import '../models/order_models.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/order_cache_service.dart';

class OrderService {
  static const String baseUrl = 'http://192.168.101.56:5000/api/v1/orders';

  // This method will check connectivity and decide whether to save locally or send to server
  static Future<OrderResponse> createOrder({
    required String phoneNumber,
    required List<Product> items,
    required String orderNumber,
  }) async {
    try {
      // Check connectivity
      final connectivityService = ConnectivityService();
      final isConnected = await connectivityService.checkConnectivity();
      
      // Convert Product items to OrderItemData for consistent storage
      final List<OrderItemData> orderItems = items.map((item) => OrderItemData(
        productId: item.id,
        productCode: item.proCode,
        productName: item.productName,
        quantity: item.quantity,
        unitPrice: item.price,
        totalPrice: item.price * item.quantity,
      )).toList();
      
      // Calculate total amount
      final double totalAmount = orderItems.fold(
        0, (sum, item) => sum + item.totalPrice);
      
      // If offline, save to local cache
      if (!isConnected) {
        final success = await OrderCacheService.instance.saveOrderOffline(
          phoneNumber: phoneNumber,
          items: orderItems,
          orderNumber: orderNumber,
          totalAmount: totalAmount,
          userId: AuthService.currentUser?.id,
        );
        
        if (success) {
          return OrderResponse(
            success: true,
            message: 'Order saved offline. Will sync when online.',
            data: OrderData(
              id: '0', // Use 0 for local orders
              orderNumber: orderNumber,
              phoneNumber: phoneNumber,
              userId: AuthService.currentUser?.id,
              totalAmount: totalAmount,
              createdAt: DateTime.now(),
              items: orderItems,
            ),
          );
        } else {
          return OrderResponse(
            success: false,
            message: 'Failed to save order offline.',
            data: null,
          );
        }
      }
      
      // If online, send to server
      return await createOrderOnServer(
        phoneNumber: phoneNumber,
        items: items.map((item) => OrderItem(
          productId: item.id,
          quantity: item.quantity,
        )).toList(),
        orderNumber: orderNumber,
      );
    } catch (e) {
      debugPrint('Error creating order: $e');
      return OrderResponse(
        success: false,
        message: 'Error: ${e.toString()}',
        data: null,
      );
    }
  }

  // This method sends the order directly to the server
  static Future<OrderResponse> createOrderOnServer({
    required String phoneNumber,
    required List<OrderItem> items,
    required String orderNumber,
  }) async {
    try {
      // Get auth token if available
      final String? token = AuthService.token;
      
      // Prepare headers
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      
      // Add auth token if available
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
      
      // Create order request
      final OrderRequest orderRequest = OrderRequest(
        phoneNumber: phoneNumber,
        items: items,
        orderNumber: orderNumber,
      );
      
      // Make API call
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: headers,
        body: json.encode(orderRequest.toJson()),
      );
      
      // Parse response
      if (response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return OrderResponse.fromJson(responseData);
      } else {
        // Handle error response
        String errorMessage = 'Failed to create order';
        try {
          final Map<String, dynamic> errorData = json.decode(response.body);
          errorMessage = errorData['message'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }
        
        return OrderResponse(
          success: false,
          message: errorMessage,
          data: null,
        );
      }
    } catch (e) {
      debugPrint('Error creating order on server: $e');
      return OrderResponse(
        success: false,
        message: 'Network error: ${e.toString()}',
        data: null,
      );
    }
  }

  // Modified to handle offline mode and include pending orders when online
  static Future<OrderHistoryResponse> getOrderHistory({int page = 1, int limit = 999999}) async {
    try {
      // Check connectivity
      final connectivityService = ConnectivityService();
      final isConnected = await connectivityService.checkConnectivity();
      
      // If offline, get from local cache
      if (!isConnected) {
        final cachedOrders = await OrderCacheService.instance.getAllCachedOrders();
        
        // Sort orders by sync status and time (pending first, then by newest time)
        cachedOrders.sort((a, b) {
          // First priority: sync status (pending > failed > synced)
          if (a.syncStatus != b.syncStatus) {
            if (a.syncStatus == 'pending') return -1;
            if (b.syncStatus == 'pending') return 1;
            if (a.syncStatus == 'failed') return -1;
            if (b.syncStatus == 'failed') return 1;
          }
          // Second priority: newest first within same status
          return b.createdAt.compareTo(a.createdAt);
        });
        
        return OrderHistoryResponse(
          success: true,
          data: cachedOrders,
          pagination: PaginationData(
            total: cachedOrders.length,
            page: 1,
            limit: cachedOrders.length,
            totalPages: 1,
          ),
        );
      }
      
      // Get auth token
      final String? token = AuthService.token;
      
      if (token == null) {
        return OrderHistoryResponse(
          success: false,
          data: [],
          pagination: PaginationData(total: 0, page: page, limit: limit, totalPages: 0),
        );
      }
      
      // Prepare headers
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };
      
      // Make API call to get all orders (unlimited)
      final response = await http.get(
        Uri.parse('$baseUrl/my-orders'),
        headers: headers,
      );
      
      // Parse response
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        final orderHistoryResponse = OrderHistoryResponse.fromJson(responseData);
        
        // Save server orders to cache with synced status
        if (orderHistoryResponse.success && orderHistoryResponse.data.isNotEmpty) {
          for (final order in orderHistoryResponse.data) {
            await OrderCacheService.instance.saveServerOrderToCache(order);
          }
        }
        
        // Get all cached orders (including pending and failed ones)
        final allCachedOrders = await OrderCacheService.instance.getAllCachedOrders();
        
        // Remove duplicates - prefer server data over cached data for synced orders
        final Map<String, OrderHistoryData> uniqueOrders = {};
        
        // First add all cached orders
        for (final order in allCachedOrders) {
          uniqueOrders[order.orderNumber] = order;
        }
        
        // Then override with server orders (they have the latest sync status)
        for (final order in orderHistoryResponse.data) {
          uniqueOrders[order.orderNumber] = order;
        }
        
        // Convert back to list and sort by sync status and time
        final List<OrderHistoryData> finalOrders = uniqueOrders.values.toList();
        
        // Sort orders by sync status and time (pending first, then failed, then synced)
        finalOrders.sort((a, b) {
          // First priority: sync status (pending > failed > synced)
          if (a.syncStatus != b.syncStatus) {
            if (a.syncStatus == 'pending') return -1;
            if (b.syncStatus == 'pending') return 1;
            if (a.syncStatus == 'failed') return -1;
            if (b.syncStatus == 'failed') return 1;
          }
          // Second priority: newest first within same status
          return b.createdAt.compareTo(a.createdAt);
        });
        
        return OrderHistoryResponse(
          success: true,
          data: finalOrders,
          pagination: PaginationData(
            total: finalOrders.length,
            page: 1,
            limit: finalOrders.length,
            totalPages: 1,
          ),
        );
      } else {
        // Handle error response
        debugPrint('Error fetching orders: ${response.statusCode}');
        debugPrint('Response body: ${response.body}');
        
        // Even if server request fails, still show pending orders
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        if (pendingOrders.isNotEmpty) {
          final List<OrderHistoryData> pendingOrdersData = pendingOrders
              .map((order) => order.toOrderHistoryData())
              .toList();
          
          // Sort by creation date (newest first)
          pendingOrdersData.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          
          // Manual pagination for pending orders
          final int startIndex = (page - 1) * limit;
          final int endIndex = startIndex + limit < pendingOrdersData.length 
              ? startIndex + limit 
              : pendingOrdersData.length;
          
          final List<OrderHistoryData> paginatedOrders = startIndex < pendingOrdersData.length 
              ? pendingOrdersData.sublist(startIndex, endIndex)
              : [];
          
          return OrderHistoryResponse(
            success: true,
            data: paginatedOrders,
            pagination: PaginationData(
              total: pendingOrdersData.length,
              page: page,
              limit: limit,
              totalPages: (pendingOrdersData.length / limit).ceil(),
            ),
          );
        }
        
        return OrderHistoryResponse(
          success: false,
          data: [],
          pagination: PaginationData(total: 0, page: page, limit: limit, totalPages: 0),
        );
      }
    } catch (e) {
      debugPrint('Exception fetching orders: $e');
      
      // Even if there's an exception, still show pending orders
      try {
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        if (pendingOrders.isNotEmpty) {
          final List<OrderHistoryData> pendingOrdersData = pendingOrders
              .map((order) => order.toOrderHistoryData())
              .toList();
          
          // Sort by creation date (newest first)
          pendingOrdersData.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          
          // Manual pagination for pending orders
          final int startIndex = (page - 1) * limit;
          final int endIndex = startIndex + limit < pendingOrdersData.length 
              ? startIndex + limit 
              : pendingOrdersData.length;
          
          final List<OrderHistoryData> paginatedOrders = startIndex < pendingOrdersData.length 
              ? pendingOrdersData.sublist(startIndex, endIndex)
              : [];
          
          return OrderHistoryResponse(
            success: true,
            data: paginatedOrders,
            pagination: PaginationData(
              total: pendingOrdersData.length,
              page: page,
              limit: limit,
              totalPages: (pendingOrdersData.length / limit).ceil(),
            ),
          );
        }
      } catch (innerError) {
        debugPrint('Error getting pending orders: $innerError');
      }
      
      return OrderHistoryResponse(
        success: false,
        data: [],
        pagination: PaginationData(total: 0, page: page, limit: limit, totalPages: 0),
      );
    }
  }
}