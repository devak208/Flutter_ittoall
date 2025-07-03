import 'package:flutter/foundation.dart';
import '../models/product.dart';
import 'product_service.dart';

class CartService extends ChangeNotifier {
  static final CartService _instance = CartService._internal();
  factory CartService() => _instance;
  CartService._internal();

  List<Product> _cartItems = [];
  
  List<Product> get cartItems => List.unmodifiable(_cartItems);
  
  int get totalItems => _cartItems.fold(0, (sum, item) => sum + item.quantity);
  
  double get totalPrice => _cartItems.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  
  Future<bool> addProduct(String proCode) async {
    try {
      // Check if product already exists in cart
      int existingIndex = _cartItems.indexWhere((item) => item.proCode == proCode);
      
      if (existingIndex != -1) {
        // Product exists, increase quantity
        _cartItems[existingIndex].quantity++;
        notifyListeners();
        return false; // Return false to indicate it's a duplicate
      } else {
        // Fetch product details from server
        final result = await ProductService.getProductByCode(proCode);
        if (result['success'] == true) {
          Product product = result['product'];
          product.quantity = 1;
          _cartItems.add(product);
          notifyListeners();
          return true; // Return true to indicate it's a new product
        } else {
          // Fallback to creating from barcode if API fails
          Product newProduct = Product.fromBarcode(proCode);
          _cartItems.add(newProduct);
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      print('Error adding product to cart: $e');
      // Fallback to creating from barcode
      Product newProduct = Product.fromBarcode(proCode);
      _cartItems.add(newProduct);
      notifyListeners();
      return true;
    }
  }
  
  void removeProduct(String proCode) {
    _cartItems.removeWhere((item) => item.proCode == proCode);
    notifyListeners();
  }
  
  void updateQuantity(String proCode, int quantity) {
    int index = _cartItems.indexWhere((item) => item.proCode == proCode);
    if (index != -1) {
      if (quantity <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index].quantity = quantity;
      }
      notifyListeners();
    }
  }
  
  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }
  
  Product? getProduct(String proCode) {
    try {
      return _cartItems.firstWhere((item) => item.proCode == proCode);
    } catch (e) {
      return null;
    }
  }
}
