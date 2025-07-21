import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import '../models/product.dart';
import 'product_service.dart';
import 'package:flutter/widgets.dart';

class ProductCacheService {
  static const String _boxName = 'products';
  static const String _lastSyncKey = 'last_sync';
  static Box<Product>? _productBox;
  static Box? _metaBox;
  
  static ProductCacheService? _instance;
  
  ProductCacheService._();
  
  static ProductCacheService get instance {
    _instance ??= ProductCacheService._();
    return _instance!;
  }

  /// Initialize Hive and open the product cache box
  Future<void> init() async {
    if (_productBox?.isOpen == true) return;
    
    await Hive.initFlutter();
    
    // Register the Product adapter if not already registered
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ProductAdapter());
    }
    
    _productBox = await Hive.openBox<Product>(_boxName);
    _metaBox = await Hive.openBox('meta');
  }

  /// Sync all products from server and store locally
  Future<bool> syncProducts({BuildContext? context}) async {
    try {
      // Show syncing notification if context is provided
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                SizedBox(width: 16),
                Text('Syncing product data...', style: TextStyle(color: Colors.white)),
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
      
      final products = await ProductService.getAllProducts();
      
      if (products.isNotEmpty) {
        // Clear existing cache
        await _productBox?.clear();
        
        // Store all products with proCode as key for fast lookup
        for (final product in products) {
          await _productBox?.put(product.proCode, product);
        }
        
        // Update last sync timestamp
        await _metaBox?.put(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
        
        // Print the stored data for verification
        print('Synced ${products.length} products to local cache');
        print('Sample of stored products:');
        final sampleSize = products.length > 5 ? 5 : products.length;
        for (int i = 0; i < sampleSize; i++) {
          print('Product ${i+1}: ${products[i].productName} (${products[i].proCode}) - \$${products[i].price}');
        }
        
        // Dismiss the syncing notification and show success if context is provided
        if (context != null) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Products synced successfully: ${products.length} products',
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
      } else {
        // Show error notification if context is provided
        if (context != null) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No products available to sync',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.orange[700],
              duration: Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              margin: EdgeInsets.all(16),
            ),
          );
        }
        
        return false;
      }
    } catch (e) {
      print('Error syncing products: $e');
      
      // Show error notification if context is provided
      if (context != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error syncing products: ${e.toString()}',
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
    }
  }

  /// Search products by code pattern in local cache
  List<Product> searchProductsByCodePattern(String pattern) {
    try {
      if (_productBox == null) return [];
      
      final products = _productBox!.values.where((product) {
        return product.proCode.toLowerCase().contains(pattern.toLowerCase());
      }).toList();
      
      return products;
    } catch (e) {
      print('Error searching products in cache: $e');
      return [];
    }
  }

  /// Get product by product code from local cache
  Product? getProductByCode(String proCode) {
    try {
      return _productBox?.get(proCode);
    } catch (e) {
      print('Error getting product from cache: $e');
      return null;
    }
  }

  /// Check if we have products cached
  bool get hasProducts => _productBox?.isNotEmpty ?? false;

  /// Get number of cached products
  int get productCount => _productBox?.length ?? 0;

  /// Get last sync timestamp
  DateTime? get lastSync {
    final timestamp = _metaBox?.get(_lastSyncKey);
    if (timestamp != null) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    return null;
  }

  /// Check if cache needs refresh (older than configured hours)
  bool get needsRefresh {
    final lastSyncTime = lastSync;
    if (lastSyncTime == null) return true;
    
    final now = DateTime.now();
    final difference = now.difference(lastSyncTime);
    final refreshHours = int.tryParse(dotenv.env['PRODUCT_CACHE_REFRESH_HOURS'] ?? '') ?? 24;
    return difference.inHours >= refreshHours;
  }

  /// Get all cached products (for admin/debug purposes)
  List<Product> getAllCachedProducts() {
    try {
      return _productBox?.values.toList() ?? [];
    } catch (e) {
      print('Error getting all cached products: $e');
      return [];
    }
  }

  /// Close the cache
  Future<void> close() async {
    await _productBox?.close();
    await _metaBox?.close();
  }
}
