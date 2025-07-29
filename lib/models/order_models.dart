import '../models/product.dart';

class OrderRequest {
  final String? userId;
  final String phoneNumber;
  final List<OrderItem> items;
  final String orderNumber;

  OrderRequest({
    this.userId,
    required this.phoneNumber,
    required this.items,
    required this.orderNumber,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'phoneNumber': phoneNumber,
      'items': items.map((item) => item.toJson()).toList(),
      'orderNumber': orderNumber,
    };
  }
}

class OrderItem {
  final String productId;
  final int quantity;

  OrderItem({
    required this.productId,
    required this.quantity,
  });

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
    };
  }
}

class OrderResponse {
  final bool success;
  final String message;
  final OrderData? data;

  OrderResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory OrderResponse.fromJson(Map<String, dynamic> json) {
    return OrderResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: json['data'] != null ? OrderData.fromJson(json['data']) : null,
    );
  }
}

class OrderData {
  final String id;
  final String orderNumber;
  final String phoneNumber;
  final String? userId;
  final double totalAmount;
  final DateTime createdAt;
  final List<OrderItemData> items;

  OrderData({
    required this.id,
    required this.orderNumber,
    required this.phoneNumber,
    this.userId,
    required this.totalAmount,
    required this.createdAt,
    required this.items,
  });

  factory OrderData.fromJson(Map<String, dynamic> json) {
    return OrderData(
      id: json['id'].toString(),
      orderNumber: json['orderNumber'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      userId: json['userId']?.toString(),
      totalAmount: double.tryParse(json['totalAmount'].toString()) ?? 0.0,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      items: json['items'] != null
          ? List<OrderItemData>.from(
              json['items'].map((item) => OrderItemData.fromJson(item)))
          : [],
    );
  }
}

class OrderItemData {
  final String productId;
  final String productCode;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  OrderItemData({
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory OrderItemData.fromJson(Map<String, dynamic> json) {
    return OrderItemData(
      productId: json['productId'].toString(),
      productCode: json['productCode'] ?? '',
      productName: json['productName'] ?? '',
      quantity: int.tryParse(json['quantity'].toString()) ?? 0,
      unitPrice: double.tryParse(json['unitPrice'].toString()) ?? 0.0,
      totalPrice: double.tryParse(json['totalPrice'].toString()) ?? 0.0,
    );
  }
}

// Add these new models for order history
class OrderHistoryResponse {
  final bool success;
  final List<OrderHistoryData> data;
  final PaginationData pagination;

  OrderHistoryResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory OrderHistoryResponse.fromJson(Map<String, dynamic> json) {
    return OrderHistoryResponse(
      success: json['success'] ?? false,
      data: json['data'] != null
          ? List<OrderHistoryData>.from(
              json['data'].map((item) => OrderHistoryData.fromJson(item)))
          : [],
      pagination: json['pagination'] != null
          ? PaginationData.fromJson(json['pagination'])
          : PaginationData(total: 0, page: 1, limit: 10, totalPages: 0),
    );
  }
}

class OrderHistoryData {
  final int id;
  final int userId;
  final String phoneNumber;
  final String orderNumber;
  final double totalAmount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<OrderItemData> items;
  final UserData user;
  // Add new fields for sync status
  final bool isSynced;
  final String syncStatus;

  OrderHistoryData({
    required this.id,
    required this.userId,
    required this.phoneNumber,
    required this.orderNumber,
    required this.totalAmount,
    required this.createdAt,
    required this.updatedAt,
    required this.items,
    required this.user,
    // Add new parameters with default values
    this.isSynced = true,
    this.syncStatus = "synced",
  });

  factory OrderHistoryData.fromJson(Map<String, dynamic> json) {
    // Parse the UTC timestamps
    DateTime createdAtUtc = DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now();
    DateTime updatedAtUtc = DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now();
    
    // Convert to IST by adding 5 hours and 30 minutes
    DateTime createdAtIst = createdAtUtc.add(Duration(hours: 5, minutes: 30));
    DateTime updatedAtIst = updatedAtUtc.add(Duration(hours: 5, minutes: 30));
    
    return OrderHistoryData(
      id: json['id'] ?? 0,
      userId: json['userId'] ?? 0,
      phoneNumber: json['phoneNumber'] ?? '',
      orderNumber: json['orderNumber'] ?? '',
      totalAmount: double.tryParse(json['totalAmount'].toString()) ?? 0.0,
      createdAt: createdAtIst,
      updatedAt: updatedAtIst,
      items: json['items'] != null
          ? List<OrderItemData>.from(
              json['items'].map((item) => OrderItemData.fromJson(item)))
          : [],
      user: json['user'] != null
          ? UserData.fromJson(json['user'])
          : UserData(id: 0, name: '', email: '', role: '', emailVerified: false),
      // Server orders are always synced
      isSynced: true,
      syncStatus: "synced",
    );
  }
}

class UserData {
  final int id;
  final String name;
  final String email;
  final bool emailVerified;
  final String? image;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserData({
    required this.id,
    required this.name,
    required this.email,
    required this.emailVerified,
    this.image,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      emailVerified: json['emailVerified'] ?? false,
      image: json['image'],
      role: json['role'] ?? '',
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
    );
  }
}

class PaginationData {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  PaginationData({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PaginationData.fromJson(Map<String, dynamic> json) {
    return PaginationData(
      total: json['total'] ?? 0,
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 10,
      totalPages: json['totalPages'] ?? 0,
    );
  }
}