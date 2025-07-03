import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product.dart';

class ProductService {
  static const String baseUrl = 'http://192.168.138.11:5000/api/v1/products';

  // Get all products with pagination and search
  static Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
    bool includeInactive = false,
  }) async {
    try {
      String url = '$baseUrl?page=$page&limit=$limit&includeInactive=$includeInactive';
      if (search != null && search.isNotEmpty) {
        url += '&search=${Uri.encodeComponent(search)}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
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
            'pagination': data['pagination'],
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
      final response = await http.get(
        Uri.parse('$baseUrl/search/code/$proCode'),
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
}
