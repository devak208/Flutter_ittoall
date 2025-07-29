import 'package:hive/hive.dart';
import '../models/order_models.dart';

part 'cached_order.g.dart';

@HiveType(typeId: 2) // Using typeId 2 since Product is 0 and DeviceApproval is 1
class CachedOrder {
  @HiveField(0)
  final String orderNumber;
  
  @HiveField(1)
  final String? userId;
  
  @HiveField(2)
  final String phoneNumber;
  
  @HiveField(3)
  final double totalAmount;
  
  @HiveField(4)
  final DateTime createdAt;
  
  @HiveField(5)
  final List<OrderItemData> items;
  
  @HiveField(6)
  final bool isSynced;
  
  @HiveField(7)
  String syncStatus; // "pending", "synced", "failed"

  CachedOrder({
    required this.orderNumber,
    this.userId,
    required this.phoneNumber,
    required this.totalAmount,
    required this.createdAt,
    required this.items,
    this.isSynced = false,
    this.syncStatus = "pending",
  });
  
  // Create a copy with updated sync status
  CachedOrder copyWithSyncStatus(String newStatus) {
    return CachedOrder(
      orderNumber: orderNumber,
      userId: userId,
      phoneNumber: phoneNumber,
      totalAmount: totalAmount,
      createdAt: createdAt,
      items: items,
      isSynced: newStatus == "synced",
      syncStatus: newStatus,
    );
  }
  
  // Convert to OrderRequest for API calls
  OrderRequest toOrderRequest() {
    return OrderRequest(
      userId: userId,
      phoneNumber: phoneNumber,
      orderNumber: orderNumber,
      items: items.map((item) => OrderItem(
        productId: item.productId,
        quantity: item.quantity,
      )).toList(),
    );
  }
  
  // Convert to OrderHistoryData for display
  OrderHistoryData toOrderHistoryData() {
    return OrderHistoryData(
      id: 0, // Local orders always have id=0
      userId: int.tryParse(userId ?? '0') ?? 0,
      phoneNumber: phoneNumber,
      orderNumber: orderNumber,
      totalAmount: totalAmount,
      createdAt: createdAt,
      updatedAt: createdAt,
      items: items,
      user: UserData(
        id: int.tryParse(userId ?? '0') ?? 0,
        name: "",
        email: "",
        emailVerified: false,
        role: "",
      ),
      // Pass the actual sync status values
      isSynced: isSynced,
      syncStatus: syncStatus,
    );
  }
}

// Adapter for OrderItemData to be stored in Hive
@HiveType(typeId: 3)
class HiveOrderItemData extends OrderItemData {
  @HiveField(0)
  @override
  final String productId;
  
  @HiveField(1)
  @override
  final String productCode;
  
  @HiveField(2)
  @override
  final String productName;
  
  @HiveField(3)
  @override
  final int quantity;
  
  @HiveField(4)
  @override
  final double unitPrice;
  
  @HiveField(5)
  @override
  final double totalPrice;
  
  HiveOrderItemData({
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  }) : super(
    productId: productId,
    productCode: productCode,
    productName: productName,
    quantity: quantity,
    unitPrice: unitPrice,
    totalPrice: totalPrice,
  );
  
  factory HiveOrderItemData.fromOrderItemData(OrderItemData item) {
    return HiveOrderItemData(
      productId: item.productId,
      productCode: item.productCode,
      productName: item.productName,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      totalPrice: item.totalPrice,
    );
  }
}