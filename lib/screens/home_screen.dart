import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import '../services/cart_service.dart';
import '../models/auth_models.dart';
import '../models/product.dart';
import 'qr_scanner_screen.dart';
import 'cart_screen.dart';
import 'access_request_screen.dart';
import '../main.dart';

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
  int _currentPage = 1;
  bool _hasMoreProducts = true;
  bool _showFab = true;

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
      if (_scrollController.offset > 100 && _showFab) {
        setState(() => _showFab = false);
      } else if (_scrollController.offset <= 100 && !_showFab) {
        setState(() => _showFab = true);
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
        print('HomeScreen: Combined validation failed: ${validationResult['reason']}');
        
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
    if (_isLoadingProducts && !isRefresh) return;
    
    setState(() {
      _isLoadingProducts = true;
      if (isRefresh) {
        _currentPage = 1;
        _products.clear();
        _hasMoreProducts = true;
      }
    });

    try {
      final result = await ProductService.getProducts(
        page: _currentPage,
        limit: 20,
        search: _searchQuery.isEmpty ? null : _searchQuery,
      );

      if (result['success']) {
        final List<Product> newProducts = result['products'];
        final pagination = result['pagination'];
        
        setState(() {
          if (isRefresh) {
            _products = newProducts;
          } else {
            _products.addAll(newProducts);
          }
          _hasMoreProducts = pagination['hasNextPage'] ?? false;
          _currentPage++;
        });
      } else {
        _showSnackBar(
          result['error'] ?? 'Failed to load products',
          backgroundColor: Colors.red[700]!,
        );
      }
    } catch (e) {
      print('Error loading products: $e');
      _showSnackBar(
        'Error loading products',
        backgroundColor: Colors.red[700]!,
      );
    } finally {
      setState(() => _isLoadingProducts = false);
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _currentPage = 1;
    });
    _loadProducts(isRefresh: true);
  }

  void _addToCart(Product product) async {
    await _cartService.addProduct(product.proCode);
    _showSnackBar(
      '${product.productName} added to cart',
      backgroundColor: successColor,
      action: SnackBarAction(
        label: 'View Cart',
        textColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => CartScreen()),
        ),
      ),
    );
  }

  void _showSnackBar(
    String message, {
    required Color backgroundColor,
    Duration duration = const Duration(seconds: 3),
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

  Widget _buildSignOutDialog() {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: EdgeInsets.all(24),
      title: Row(
        children: [
          Icon(Icons.logout, color: textSecondary, size: 24),
          SizedBox(width: 12),
          Text(
            'Sign Out',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Are you sure you want to sign out?',
            style: TextStyle(fontSize: 15, color: textSecondary, height: 1.4),
          ),
          SizedBox(height: 8),
          Text(
            'You will need to sign in again to access your account.',
            style: TextStyle(fontSize: 13, color: textSecondary, height: 1.3),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(
            'Cancel',
            style: TextStyle(color: textSecondary, fontSize: 14),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: errorColor,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: Text('Sign Out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ),
      ],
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
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: TextStyle(fontSize: 16, color: Colors.grey[700], height: 1.4)),
          SizedBox(height: 8),
          Text(
            'Please sign in again to continue using the app.',
            style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.3),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 2,
          ),
          child: Text('Sign In Again', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _buildLoadingDialog(String message) {
    return Center(
      child: Container(
        margin: EdgeInsets.all(20),
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              strokeWidth: 3,
            ),
            SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(color: Colors.black87, fontSize: 16),
              textAlign: TextAlign.center,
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
                      _currentUser?.name != null && _currentUser!.name!.isNotEmpty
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
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 13,
                      ),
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
                        MaterialPageRoute(builder: (context) => QRScannerScreen()),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.camera_alt,
                    title: 'Scan',
                    onTap: () {
                      Navigator.pop(context);
                      _showSnackBar(
                        'Scan feature coming soon',
                        backgroundColor: accentColor,
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.history,
                    title: 'History',
                    onTap: () {
                      Navigator.pop(context);
                      _showSnackBar(
                        'History feature coming soon',
                        backgroundColor: accentColor,
                      );
                    },
                  ),
                  Divider(color: borderColor, height: 32, indent: 16, endIndent: 16),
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
        leading: Icon(
          icon,
          color: iconColor ?? textSecondary,
          size: 20,
        ),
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
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: textSecondary, fontSize: 15),
          prefixIcon: Icon(Icons.search, color: textSecondary, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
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

  Widget _buildProductCard(Product product) {
    return Container(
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
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
            ),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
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
            'Discover products',
            style: TextStyle(
              color: textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.qr_code_scanner, color: textPrimary, size: 24),
              onPressed: () => Navigator.push(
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
              onPressed: () => Navigator.push(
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
                        constraints: BoxConstraints(minWidth: 16, minHeight: 16),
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
        body: _isLoading
            ? _buildLoadingState()
            : RefreshIndicator(
                onRefresh: () => _loadProducts(isRefresh: true),
                color: primaryColor,
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverToBoxAdapter(child: _buildSearchBar()),
                    _products.isEmpty && !_isLoadingProducts
                        ? SliverFillRemaining(child: _buildEmptyState())
                        : _products.isEmpty && _isLoadingProducts
                            ? SliverFillRemaining(child: _buildLoadingState())
                            : SliverPadding(
                                padding: const EdgeInsets.all(16.0),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 200, // Maximum width of each grid item
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 0.60, // Even taller cards for 3-line product names
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      if (index >= _products.length) {
                                        if (!_hasMoreProducts) return null;
                                        // Load more items
                                        _loadProducts();
                                        return const Center(
                                          child: Padding(
                                            padding: EdgeInsets.all(8.0),
                                            child: CircularProgressIndicator(
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                      primaryColor),
                                            ),
                                          ),
                                        );
                                      }
                                      final product = _products[index];
                                      return _buildProductCard(product);
                                    },
                                    childCount: _products.length +
                                        (_hasMoreProducts ? 1 : 0),
                                  ),
                                ),
                              ),
                  ],
                ),
              ),
      ),
    );
  }
}