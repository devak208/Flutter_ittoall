import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import '../services/cart_service.dart';
import '../services/product_cache_service.dart';
import '../services/connectivity_service.dart';
import '../services/order_cache_service.dart';
import '../models/auth_models.dart';
import '../models/product.dart';
import 'qr_scanner_screen.dart';
import 'cart_screen.dart';
import 'access_request_screen.dart';
import '../main.dart';
import './quick_scan.dart';
import 'order_history_screen.dart';
import 'settings_screen.dart';
import '../components/approval_expiration_timer.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  final CartService _cartService = CartService();
  final ScrollController _scrollController = ScrollController();

  late AnimationController _fabAnimationController;

  User? _currentUser;
  bool _isLoading = true;
  List<Product> _products = [];
  bool _isLoadingProducts = false;
  String _searchQuery = '';
  bool _hasMoreProducts = true;
  String? _nextCursor;
  bool _showFab = true;

  // Add these new variables for local search
  List<Product> _localSearchResults = [];
  bool _isSearching = false;
  bool _showLocalResults = false;

  // Theme colors - Clean and minimal
  static const Color primaryColor = Color(0xFF2D3748);
  static const Color accentColor = Color(0xFF4A5568);
  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupScrollListener();
    _loadUserProfile();
    _loadProducts();

    // Schedule product syncing after the first build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncProductsIfNeeded();
    });
  }

  void _initializeAnimations() {
    _fabAnimationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimationController.forward();
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      // Handle FAB visibility
      if (_scrollController.offset > 100 && _showFab) {
        setState(() => _showFab = false);
      } else if (_scrollController.offset <= 100 && !_showFab) {
        setState(() => _showFab = true);
      }

      // Handle pagination loading
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        if (_hasMoreProducts && !_isLoadingProducts && _products.isNotEmpty) {
          _loadProducts();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    try {
      print('HomeScreen: Starting user profile and device validation...');

      // Use combined validation that checks both device approval and token validity
      var validationResult = await AuthService.validateSessionAndDevice();

      if (validationResult['valid']) {
        print('HomeScreen: Combined validation successful');
        setState(() {
          _currentUser = validationResult['user'];
          _isLoading = false;
        });
      } else {
        print(
          'HomeScreen: Combined validation failed: ${validationResult['reason']}',
        );

        setState(() => _isLoading = false);

        if (validationResult['reason'] == 'device_not_approved') {
          // Device was revoked, redirect to access request
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            (Route<dynamic> route) => false,
          );
        } else if (validationResult['reason'] == 'expired' ||
            validationResult['reason'] == 'invalid' ||
            validationResult['reason'] == 'no_token') {
          _showSessionExpiredDialog(validationResult['message']);
        } else if (validationResult['reason'] == 'network_error') {
          User? cachedUser = AuthService.currentUser;
          if (cachedUser != null) {
            print('HomeScreen: Using cached user data');
            setState(() => _currentUser = cachedUser);
          }

          _showSnackBar(
            'Could not connect to server. Using offline data.',
            backgroundColor: Colors.orange[700]!,
            duration: Duration(seconds: 5),
          );
        } else {
          // Any other validation error, redirect to access request as safety
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            (Route<dynamic> route) => false,
          );
        }
      }
    } catch (e) {
      print('HomeScreen: Error loading user profile: $e');
      setState(() => _isLoading = false);

      // On error, redirect to access request screen as a safety measure
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  Future<void> _loadProducts({bool isRefresh = false}) async {
    // Prevent calling setState during build by checking if we're in the middle of a build
    if (_isLoadingProducts && !isRefresh) return;

    // Use a post-frame callback to ensure setState is not called during build
    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadProducts(isRefresh: isRefresh);
      });
      return;
    }

    setState(() {
      _isLoadingProducts = true;
      if (isRefresh) {
        _products.clear();
        _nextCursor = null;
        _hasMoreProducts = true;
      }
    });

    try {
      // Check connectivity status
      bool isConnected = await ConnectivityService().checkConnectivity();
      
      if (isConnected) {
        // Online mode - fetch from server
        final result = await ProductService.getProducts(
          limit: 20,
          cursor: isRefresh ? null : _nextCursor,
          direction: 'next',
          search: _searchQuery.isEmpty ? null : _searchQuery,
        );

        if (result['success']) {
          final List<Product> newProducts = result['products'];
          final pagination = result['pagination'];

          if (mounted) {
            setState(() {
              if (isRefresh) {
                _products = newProducts;
              } else {
                _products.addAll(newProducts);
              }
              _hasMoreProducts = pagination['hasMore'] ?? false;
              _nextCursor = pagination['nextCursor'];
            });
          }
        } else {
          _showSnackBar(
            result['error'] ?? 'Failed to load products',
            backgroundColor: Colors.red[700]!,
          );
        }
      } else {
        // Offline mode - use cached products
        _showSnackBar(
          'You are offline. Using cached products.',
          backgroundColor: Colors.orange[700]!,
          duration: Duration(seconds: 3),
        );
        
        // Get products from cache based on search query
        List<Product> cachedProducts = [];
        if (_searchQuery.isEmpty) {
          // Get all cached products
          cachedProducts = ProductCacheService.instance.getAllCachedProducts();
        } else {
          // Search in cached products
          cachedProducts = ProductCacheService.instance.searchProductsByCodePattern(_searchQuery);
        }
        
        if (mounted) {
          setState(() {
            _products = cachedProducts;
            _hasMoreProducts = false; // No pagination in offline mode
          });
        }
      }
    } catch (e) {
      print('Error loading products: $e');
      _showSnackBar(
        'Error loading products',
        backgroundColor: Colors.red[700]!,
      );
      
      // Try to load from cache as fallback
      try {
        List<Product> cachedProducts = ProductCacheService.instance.getAllCachedProducts();
        if (mounted && cachedProducts.isNotEmpty) {
          setState(() {
            _products = cachedProducts;
            _hasMoreProducts = false;
          });
          _showSnackBar(
            'Using cached products due to error',
            backgroundColor: Colors.orange[700]!,
          );
        }
      } catch (cacheError) {
        print('Error loading cached products: $cacheError');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingProducts = false);
      }
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _nextCursor = null;
      _isSearching = true;
    });

    // Check if we're online
    ConnectivityService().checkConnectivity().then((isConnected) {
      if (isConnected) {
        // Online search - use API
        // Debounce the API call to avoid too many requests
        Future.delayed(Duration(milliseconds: 500), () {
          if (query == _searchQuery) {
            _loadProducts(isRefresh: true);
          }
        });
      } else {
        // Offline search - use local cache
        _searchLocalProducts(query);
      }
    });
  }

  void _searchLocalProducts(String query) {
    if (query.isEmpty) {
      setState(() {
        _localSearchResults = [];
        _showLocalResults = false;
        // Load all cached products when search is cleared
        _products = ProductCacheService.instance.getAllCachedProducts();
      });
      return;
    }
    
    // Use the ProductCacheService to search locally
    final results = ProductCacheService.instance.searchProductsByCodePattern(query);
    
    setState(() {
      _products = results;
      _isSearching = false;
      _hasMoreProducts = false; // No pagination in local search
    });
  }
  
  void _viewProductDetails(Product product) {
    // No need to make an API call here, just use the product data we already have
    showDialog(
      context: context,
      builder: (context) => _buildProductDetailsDialog(product),
    );
    
    // Clear search
    _searchController.clear();
    _onSearchChanged('');
  }

  Widget _buildProductDetailsDialog(Product product) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product code and close button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Code: ${product.proCode}',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 14,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                ),
              ],
            ),
            SizedBox(height: 16),
            
            // Product name
            Text(
              product.productName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 8),
            
            // Price
            Text(
              '₹${product.price.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
            SizedBox(height: 16),
            
            // Description if available
            if (product.description != null && product.description!.isNotEmpty) ...[              Text(
                'Description:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                product.description!,
                style: TextStyle(
                  fontSize: 14,
                  color: textSecondary,
                ),
              ),
              SizedBox(height: 16),
            ],
            
            // Add to cart button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _addToCart(product);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _addToCart(Product product) async {
    try {
      // Use addProductFromCache instead of addProduct to avoid redundant API calls
      final isNewAddition = await _cartService.addProductFromCache(product);

      // Show appropriate message
      final message =
          isNewAddition
              ? '${product.productName} added to cart'
              : 'Quantity updated in cart';

      _showSnackBar(
        message,
        backgroundColor: successColor,
        action: SnackBarAction(
          label: 'View Cart',
          textColor: Colors.white,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => CartScreen()),
            );
          },
        ),
      );
    } catch (e) {
      _showSnackBar('Error adding to cart: $e', backgroundColor: errorColor);
    }
  }

  void _showSnackBar(
    String message, {
    required Color backgroundColor,
    Duration duration = const Duration(seconds: 1),
    SnackBarAction? action,
  }) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          backgroundColor: backgroundColor,
          duration: duration,
          action: action,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _handleSignOut() async {
    // Check if offline and has pending orders
    final connectivityService = ConnectivityService();
    final isConnected = await connectivityService.checkConnectivity();
    
    if (!isConnected) {
      // Check for pending orders when offline
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      if (pendingOrders.isNotEmpty) {
        _showOfflineLogoutRestrictionDialog(pendingOrders.length);
        return;
      }
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildSignOutDialog(),
    );

    if (result == true) {
      _showLoadingDialog('Signing out...');

      await AuthService.signOut();
      print('HomeScreen: Sign out completed, navigating to splash...');

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => SplashScreen()),
        (route) => false,
      );
    }
  }

  void _showSessionExpiredDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildSessionExpiredDialog(message),
    );
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildLoadingDialog(message),
    );
  }

  void _showOfflineLogoutRestrictionDialog(int pendingOrdersCount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildOfflineLogoutRestrictionDialog(pendingOrdersCount),
    );
  }

  Widget _buildSignOutDialog() {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon container
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: backgroundColor,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout, color: errorColor, size: 28),
            ),
            SizedBox(height: 24),

            // Title
            Text(
              'Sign Out',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 16),

            // Message
            Text(
              'Are you sure you want to sign out?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: textSecondary, height: 1.4),
            ),
            SizedBox(height: 8),
            Text(
              'You will need to sign in again to access your account.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: textSecondary, height: 1.3),
            ),
            SizedBox(height: 24),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Cancel button
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16),
                // Sign out button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: errorColor,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionExpiredDialog(String message) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: EdgeInsets.all(24),
      title: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.access_time, color: accentColor, size: 24),
          ),
          SizedBox(width: 16),
          Text(
            'Session Expired',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              height: 1.4,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Please sign in again to continue using the app.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              height: 1.3,
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            _showLoadingDialog('Redirecting to login...');
            await AuthService.signOut();
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => SplashScreen()),
              (route) => false,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 2,
          ),
          child: Text(
            'Sign In Again',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingDialog(String message) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Loading animation with container
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: backgroundColor,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                  strokeWidth: 3,
                ),
              ),
            ),
            SizedBox(height: 24),

            // Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineLogoutRestrictionDialog(int pendingOrdersCount) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon container
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off, color: Colors.orange, size: 28),
            ),
            SizedBox(height: 24),

            // Title
            Text(
              'Cannot Sign Out',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 16),

            // Message
            Text(
              'You have $pendingOrdersCount pending order${pendingOrdersCount > 1 ? 's' : ''} that need to be synced when online.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: textSecondary, height: 1.4),
            ),
            SizedBox(height: 8),
            Text(
              'Please connect to the internet to sync your orders before signing out.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: textSecondary, height: 1.3),
            ),
            SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                // View Orders button
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => OrderHistoryScreen()),
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'View Orders',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16),
                // OK button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'OK',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Clean User Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: backgroundColor,
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: textPrimary,
                    child: Text(
                      _currentUser?.name != null &&
                              _currentUser!.name!.isNotEmpty
                          ? _currentUser!.name!.substring(0, 1).toUpperCase()
                          : 'U',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    _currentUser?.name ?? 'User',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_currentUser?.email != null) ...[
                    SizedBox(height: 2),
                    Text(
                      _currentUser!.email!,
                      style: TextStyle(color: textSecondary, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            // Menu Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerItem(
                    icon: Icons.qr_code_scanner,
                    title: 'Quick Scan',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => QRScannerScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.camera_alt,
                    title: 'Scan',
                    onTap: () {
                      Navigator.pop(context); // Close the drawer first
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => QRScannerWithQuantityScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.history,
                    title: 'History',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.settings,
                    title: 'Printer Settings',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SettingsScreen(),
                        ),
                      );
                    },
                  ),
                  Divider(
                    color: borderColor,
                    height: 32,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _buildDrawerItem(
                    icon: Icons.logout,
                    title: 'Sign Out',
                    textColor: errorColor,
                    iconColor: errorColor,
                    onTap: () {
                      Navigator.pop(context);
                      _handleSignOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? textColor,
    Color? iconColor,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? textSecondary, size: 20),
        title: Text(
          title,
          style: TextStyle(
            color: textColor ?? textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: textSecondary, fontSize: 15),
          prefixIcon: Icon(Icons.search, color: textSecondary, size: 20),
          suffixIcon:
              _searchQuery.isNotEmpty
                  ? IconButton(
                    icon: Icon(Icons.clear, color: textSecondary, size: 20),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  )
                  : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // Helper method to highlight search text
  List<TextSpan> _highlightSearchText(String text, String query) {
    if (query.isEmpty) return [TextSpan(text: text)];

    List<TextSpan> spans = [];
    int start = 0;
    int indexOfHighlight;

    String textLower = text.toLowerCase();
    String queryLower = query.toLowerCase();

    while (true) {
      indexOfHighlight = textLower.indexOf(queryLower, start);
      if (indexOfHighlight < 0) {
        // No more matches
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }

      if (indexOfHighlight > start) {
        // Add text before highlight
        spans.add(TextSpan(text: text.substring(start, indexOfHighlight)));
      }

      // Add highlighted text
      spans.add(
        TextSpan(
          text: text.substring(
            indexOfHighlight,
            indexOfHighlight + query.length,
          ),
          style: TextStyle(
            backgroundColor: Colors.yellow.withOpacity(0.3),
            fontWeight: FontWeight.bold,
          ),
        ),
      );

      start = indexOfHighlight + query.length;
    }

    return spans;
  }

  Widget _buildProductCard(Product product) {
    return GestureDetector(
    /*   onTap: () => _viewProductDetails(product), */
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image Area
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Center(
                  child: Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 24,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
            ),

            // Product Details
            Expanded(
              flex: 3,
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Name
                    Expanded(
                      child: Text(
                        product.productName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    SizedBox(height: 8),

                    // Price and Add Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '₹${product.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _addToCart(product),
                          child: Container(
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: textPrimary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.add,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: accentColor,
            ),
          ),
          SizedBox(height: 24),
          Text(
            _searchQuery.isEmpty
                ? 'No products available'
                : 'No products found',
            style: TextStyle(
              fontSize: 20,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty
                ? 'Products will appear here when available'
                : 'Try searching with different keywords',
            style: TextStyle(fontSize: 16, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          if (_searchQuery.isNotEmpty) ...[
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _searchController.clear();
                _onSearchChanged('');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Clear Search'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            strokeWidth: 3,
          ),
          SizedBox(height: 16),
          Text(
            'Loading products...',
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Future<void> _syncProductsIfNeeded() async {
    // Check connectivity first
    bool isConnected = await ConnectivityService().checkConnectivity();
    
    if (!isConnected) {
      print('HomeScreen: Offline mode - skipping product sync');
      // Check if we have any cached products
      if (!ProductCacheService.instance.hasProducts) {
        _showSnackBar(
          'You are offline with no cached products. Some features may be limited.',
          backgroundColor: Colors.orange[700]!,
          duration: Duration(seconds: 5),
        );
      } else {
        _showSnackBar(
          'Offline mode: Using ${ProductCacheService.instance.productCount} cached products',
          backgroundColor: Colors.blue[700]!,
          duration: Duration(seconds: 3),
        );
      }
      return;
    }
    
    // We're online, check if sync is needed
    if (ProductCacheService.instance.needsRefresh ||
        !ProductCacheService.instance.hasProducts) {
      // Sync products with context to show SnackBar notifications
      bool synced = await ProductCacheService.instance.syncProducts(
        context: context,
      );

      // Print all cached products for verification
      if (synced) {
        final allProducts = ProductCacheService.instance.getAllCachedProducts();
        print('All cached products (${allProducts.length}):');
        for (final product in allProducts.take(5)) { // Log just first 5 for brevity
          print(
            '${product.proCode}: ${product.productName} - ₹${product.price}',
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: Icon(Icons.menu, color: textPrimary),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: Text(
            'Home',
            style: TextStyle(
              color: textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 10),
              child: ApprovalExpirationTimer(),
            ),
            IconButton(
              icon: Icon(Icons.qr_code_scanner, color: textPrimary, size: 24),
              onPressed:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => QRScannerScreen()),
                  ),
            ),
            SizedBox(width: 8),
          ],
        ),
        drawer: _buildDrawer(),
        floatingActionButton: AnimatedBuilder(
          animation: _cartService,
          builder: (context, child) {
            return FloatingActionButton(
              onPressed:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CartScreen()),
                  ),
              backgroundColor: textPrimary,
              foregroundColor: Colors.white,
              elevation: 2,
              child: Stack(
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 24),
                  if (_cartService.totalItems > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: errorColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${_cartService.totalItems}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        body:
            _isLoading
                ? _buildLoadingState()
                : RefreshIndicator(
                  onRefresh: () => _loadProducts(isRefresh: true),
                  color: primaryColor,
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      SliverToBoxAdapter(child: _buildSearchBar()),
                      // Show grid
                      _products.isEmpty && !_isLoadingProducts
                          ? SliverFillRemaining(child: _buildEmptyState())
                          : _products.isEmpty && _isLoadingProducts
                          ? SliverFillRemaining(child: _buildLoadingState())
                          : SliverPadding(
                            padding: const EdgeInsets.all(16.0),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 200,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 0.60,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final product = _products[index];
                                return _buildProductCard(product);
                              }, childCount: _products.length),
                            ),
                          ),
                      // Add loading spinner as a separate sliver when loading more products
                      if (_hasMoreProducts &&
                          _isLoadingProducts &&
                          _products.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Container(
                            padding: EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  primaryColor,
                                ),
                                strokeWidth: 3,
                              ),
                            ),
                          ),
                        ),
                      // Add some bottom padding
                      SliverToBoxAdapter(
                        child: SizedBox(height: 80), // Extra space for FAB
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}
