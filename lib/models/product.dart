class Product {
  final String id;
  final String proCode;
  final String productName;
  final double price;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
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
      id: json['id'] ?? '',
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
