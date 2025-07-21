import 'package:hive/hive.dart';

part 'product.g.dart';

@HiveType(typeId: 0)
class Product {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String proCode;
  
  @HiveField(2)
  final String productName;
  
  @HiveField(3)
  final double price;
  
  @HiveField(4)
  final String? description;
  
  @HiveField(5)
  final bool isActive;
  
  @HiveField(6)
  final DateTime createdAt;
  
  @HiveField(7)
  final DateTime updatedAt;
  
  @HiveField(8)
  int quantity; // For cart functionality

  Product({
    required this.id,
    required this.proCode,
    required this.productName,
    required this.price,
    this.description,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.quantity = 1,
  });

  factory Product.fromBarcode(String barcode) {
    // For backward compatibility with QR scanner
    return Product(
      id: barcode,
      proCode: barcode,
      productName: 'Product ${barcode.substring(0, barcode.length > 8 ? 8 : barcode.length)}',
      price: 0.0,
      description: 'Scanned product',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'].toString(), // Convert int to String
      proCode: json['proCode'] ?? '',
      productName: json['productName'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      description: json['description'],
      isActive: json['isActive'] ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      quantity: json['quantity'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'proCode': proCode,
      'productName': productName,
      'price': price.toString(),
      'description': description,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'quantity': quantity,
    };
  }

  // For backward compatibility
  String get name => productName;
  String get barcode => proCode;
}
