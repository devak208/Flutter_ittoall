import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/product.dart';

class ProductService {
  static final String baseUrl = dotenv.env['PRODUCT_API_BASE_URL'] ?? 'http://192.168.101.56:5000/api/v1/products';

  // Get products with cursor-based pagination for infinite scroll
  static Future<Map<String, dynamic>> getProducts({
    int? limit = 20,
    String? cursor,
    String direction = 'next',
    String? search,
    bool includeInactive = false,
  }) async {
    try {
      String url = '$baseUrl?limit=$limit&includeInactive=$includeInactive';
      
      // Add cursor and direction parameters if cursor is provided
      if (cursor != null) {
        url += '&cursor=$cursor&direction=$direction';
      }
      
      // Add search parameter if provided
      if (search != null && search.isNotEmpty) {
        url += '&search=${Uri.encodeComponent(search)}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-store',
        },
      );

      print('Products response status: ${response.statusCode}');
      print('Products response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final products = (data['data'] as List)
              .map((productJson) => Product.fromJson(productJson))
              .toList();
          
          return {
            'success': true,
            'products': products,
            'pagination': data['pagination'] ?? {
              'hasMore': false,
              'nextCursor': null,
              'prevCursor': null,
            },
          };
        }
      }
      
      return {
        'success': false,
        'error': 'Failed to load products',
        'products': <Product>[],
      };
    } catch (e) {
      print('Error getting products: $e');
      return {
        'success': false,
        'error': 'Network error: Could not connect to server',
        'products': <Product>[],
      };
    }
  }

  // Get product by product code (for QR scanning)
  static Future<Map<String, dynamic>> getProductByCode(String proCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$proCode?byCode=true'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('Product by code response status: ${response.statusCode}');
      print('Product by code response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return {
            'success': true,
            'product': Product.fromJson(data['data']),
          };
        }
      }
      
      return {
        'success': false,
        'error': 'Product not found',
      };
    } catch (e) {
      print('Error getting product by code: $e');
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  // Search products by code (partial matching)
  static Future<List<Product>> searchProductsByCode(String proCode) async {
    try {
      final searchEndpoint = dotenv.env['PRODUCT_SEARCH_ENDPOINT'] ?? '/search/code';
      final response = await http.get(
        Uri.parse('$baseUrl$searchEndpoint/$proCode'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return (data['data'] as List)
              .map((productJson) => Product.fromJson(productJson))
              .toList();
        }
      }
      
      return [];
    } catch (e) {
      print('Error searching products by code: $e');
      return [];
    }
  }

  // Get all products at once (without pagination) using the new API endpoint
  static Future<List<Product>> getAllProductsAtOnce() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/all'),
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-store',
        },
      );

      print('All products response status: ${response.statusCode}');
      print('All products response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return (data['data'] as List)
              .map((productJson) => Product.fromJson(productJson))
              .toList();
        }
      }
      
      return [];
    } catch (e) {
      print('Error getting all products at once: $e');
      return [];
    }
  }

  // Get all products (for syncing to local cache)
  static Future<List<Product>> getAllProducts() async {
    try {
      // Try to use the new /all endpoint first
      try {
        final products = await getAllProductsAtOnce();
        if (products.isNotEmpty) {
          return products;
        }
      } catch (e) {
        print('Error using /all endpoint, falling back to pagination: $e');
      }
      
      // Fall back to pagination if the /all endpoint fails
      List<Product> allProducts = [];
      String? cursor;
      final int limit = int.tryParse(dotenv.env['PRODUCT_FETCH_LIMIT'] ?? '') ?? 100;
      
      while (true) {
        final result = await getProducts(
          limit: limit,
          cursor: cursor,
          direction: 'next',
          includeInactive: false, // Only sync active products
        );
        
        if (result['success'] == true) {
          final products = result['products'] as List<Product>;
          if (products.isEmpty) break; // No more products
          
          allProducts.addAll(products);
          
          // Check if we have more products
          final pagination = result['pagination'];
          if (pagination != null && pagination['hasMore'] == true && pagination['nextCursor'] != null) {
            cursor = pagination['nextCursor'];
          } else {
            break;
          }
        } else {
          break;
        }
      }
      
      return allProducts;
    } catch (e) {
      print('Error getting all products: $e');
      return [];
    }
  }
}
