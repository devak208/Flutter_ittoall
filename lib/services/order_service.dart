import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // Add this import for debugPrint
import '../models/order_models.dart';
import '../models/product.dart';
import '../services/auth_service.dart'; // Replace session_utils with auth_service

class OrderService {
  static const String baseUrl = 'http://192.168.35.156:5000/api/v1/orders';

  static Future<OrderResponse> createOrder({
    required String phoneNumber,
    required List<Product> items,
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
      
      // Prepare order items
      final List<OrderItem> orderItems = items.map((item) => OrderItem(
        productId: item.id,
        quantity: item.quantity,
      )).toList();
      
      // Create order request
      final OrderRequest orderRequest = OrderRequest(
        phoneNumber: phoneNumber,
        items: orderItems,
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
      debugPrint('Error creating order: $e');
      return OrderResponse(
        success: false,
        message: 'Network error: ${e.toString()}',
        data: null,
      );
    }
  }

  // Add this method to fetch order history
  static Future<OrderHistoryResponse> getOrderHistory({int page = 1, int limit = 10}) async {
    try {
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
      
      // Make API call
      final response = await http.get(
        Uri.parse('$baseUrl/my-orders?page=$page&limit=$limit'),
        headers: headers,
      );
      
      // Parse response
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return OrderHistoryResponse.fromJson(responseData);
      } else {
        // Handle error response
        debugPrint('Error fetching orders: ${response.statusCode}');
        debugPrint('Response body: ${response.body}');
        
        return OrderHistoryResponse(
          success: false,
          data: [],
          pagination: PaginationData(total: 0, page: page, limit: limit, totalPages: 0),
        );
      }
    } catch (e) {
      debugPrint('Exception fetching orders: $e');
      return OrderHistoryResponse(
        success: false,
        data: [],
        pagination: PaginationData(total: 0, page: page, limit: limit, totalPages: 0),
      );
    }
  }
}