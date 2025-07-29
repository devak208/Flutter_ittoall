import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/order_models.dart';
import '../services/order_service.dart';
import '../services/order_cache_service.dart';
import '../services/connectivity_service.dart';
import '../services/product_cache_service.dart';
import '../utils/date_formatter.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});
  
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> with SingleTickerProviderStateMixin {
  // Theme colors - Clean and minimal
  final Color primaryColor = Color(0xFF2D3748);
  final Color accentColor = Color(0xFF4A5568);
  final Color backgroundColor = Color(0xFFF7FAFC);
  final Color cardColor = Colors.white;
  final Color textPrimary = Color(0xFF2D3748);
  final Color textSecondary = Color(0xFF718096);
  final Color borderColor = Color(0xFFE2E8F0);
  final Color successColor = Color(0xFF48BB78);
  final Color errorColor = Color(0xFFE53E3E);
  final Color warningColor = Color(0xFFED8936);

  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  List<OrderHistoryData> _orders = [];
  final ScrollController _scrollController = ScrollController();
  late AnimationController _refreshAnimationController;
  late Animation<double> _refreshAnimation;
  bool _isInitialLoad = true; // Flag to track initial load

  @override
  void initState() {
    super.initState();
    _refreshAnimationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 1),
    );
    _refreshAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _refreshAnimationController,
      curve: Curves.easeInOut,
    ));
    _setupScrollListener();
    _loadOrders();
  }

  void _setupScrollListener() {
    // No pagination needed anymore since we fetch all orders at once
  }

  Future<void> _loadOrders() async {
    // Remove this condition that's preventing the API call
    // if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
    });

    try {
      // Only show pulling notification if not initial load
      if (!_isInitialLoad && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                SizedBox(width: 16),
                Text('Pulling orders from server...', style: TextStyle(color: Colors.white)),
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
      
      final response = await OrderService.getOrderHistory();
      
      // Hide pulling notification if not initial load
      if (!_isInitialLoad && mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (response.success) {
            _orders = response.data;
            
            // Only show success notification if not initial load
            if (!_isInitialLoad) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Orders loaded: ${response.data.length} order(s) found',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: Colors.green[700],
                  duration: Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  margin: EdgeInsets.all(16),
                ),
              );
            }
          } else {
            _hasError = true;
            _errorMessage = 'Failed to load orders. Please try again.';
            
            // Only show error notification if not initial load
            if (!_isInitialLoad) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Failed to pull orders from server',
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
          }
        });
      }
    } catch (e) {
      // Hide pulling notification if not initial load
      if (!_isInitialLoad && mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'An error occurred. Please try again.';
        });
        
        // Only show error notification if not initial load
        if (!_isInitialLoad) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error pulling orders: ${e.toString()}',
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
      }
    } finally {
      _refreshAnimationController.stop();
      // Mark initial load as complete
      if (_isInitialLoad) {
        _isInitialLoad = false;
      }
    }
  }


  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: errorColor,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<void> _onRefresh() async {
    _refreshAnimationController.repeat();
    await _loadOrders();
    _refreshAnimationController.stop();
  }

  // Enhanced method to sync both orders and products
  Future<void> _syncPendingOrders() async {
    // Check connectivity first
    final connectivityService = ConnectivityService();
    final isConnected = await connectivityService.checkConnectivity();
    
    if (!isConnected) {
      if (mounted) {
        _showErrorSnackBar('No internet connection. Please try again when online.');
      }
      return;
    }
    
    if (!mounted) return;
    
    // Show comprehensive sync notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 16),
            Text(
              'Syncing orders and products...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        backgroundColor: Colors.blue[700],
        duration: Duration(seconds: 30),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: EdgeInsets.all(16),
      ),
    );
    
    bool orderSyncSuccess = false;
    bool productSyncSuccess = false;
    int syncedOrders = 0;
    
    try {
      // First, sync pending orders
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      if (pendingOrders.isNotEmpty) {
        orderSyncSuccess = await OrderCacheService.instance.syncPendingOrders();
        syncedOrders = pendingOrders.length;
      } else {
        orderSyncSuccess = true; // No orders to sync means success
      }
      
      // Then, sync products to ensure they're up to date
      try {
        productSyncSuccess = await ProductCacheService.instance.syncProducts();
      } catch (e) {
        print('Product sync error: $e');
        productSyncSuccess = false;
      }
      
    } catch (e) {
      print('Order sync error: $e');
      orderSyncSuccess = false;
    }
    
    // Hide the syncing notification
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      // Show result notification
      String message;
      Color backgroundColor;
      
      if (orderSyncSuccess && productSyncSuccess) {
        if (syncedOrders > 0) {
          message = 'Successfully synced $syncedOrders order(s) and updated products';
        } else {
          message = 'All data is up to date - no orders to sync';
        }
        backgroundColor = Colors.green[700]!;
      } else if (orderSyncSuccess && !productSyncSuccess) {
        message = syncedOrders > 0 
            ? 'Orders synced ($syncedOrders), but product sync failed'
            : 'No orders to sync, but product sync failed';
        backgroundColor = Colors.orange[700]!;
      } else if (!orderSyncSuccess && productSyncSuccess) {
        message = 'Product sync completed, but order sync failed';
        backgroundColor = Colors.orange[700]!;
      } else {
        message = 'Sync failed - please check your connection and try again';
        backgroundColor = Colors.red[700]!;
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: backgroundColor,
          duration: Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: EdgeInsets.all(16),
        ),
      );
      
      // Reload orders after sync (regardless of success to show current state)
      await _loadOrders();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: Text(
            'Order History',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            // Add sync button to app bar
            IconButton(
              icon: Icon(Icons.sync, size: 24),
              onPressed: _syncPendingOrders,
              tooltip: 'Sync pending orders',
            ),
          ],
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.white,
        ),
        body: _isLoading
            ? _buildLoadingState()
            : _hasError
                ? _buildErrorState()
                : _orders.isEmpty
                    ? _buildEmptyState()
                    : _buildOrdersList(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => _buildSkeletonCard(),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSkeletonLine(width: 120, height: 20),
              _buildSkeletonLine(width: 80, height: 24, borderRadius: 20),
            ],
          ),
          SizedBox(height: 12),
          _buildSkeletonLine(width: 180, height: 16),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSkeletonLine(width: 80, height: 16),
              _buildSkeletonLine(width: 100, height: 20),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonLine({
    required double width,
    required double height,
    double borderRadius = 4,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: errorColor,
          ),
          SizedBox(height: 16),
          Text(
            'Oops! Something went wrong',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: textSecondary,
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadOrders,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Try Again'),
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
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long,
              size: 64,
              color: accentColor,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'No Orders Yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Your order history will appear here once you make your first purchase.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: textSecondary,
              ),
            ),
          ),
          SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Start Shopping'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: primaryColor,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.all(16),
        itemCount: _orders.length,
        itemBuilder: (context, index) {
          return _buildOrderCard(_orders[index]);
        },
      ),
    );
  }

  Widget _buildOrderCard(OrderHistoryData order) {
    // Use DateFormatter for proper timezone conversion
    final dateTimeFormatted = DateFormatter.formatDateAndTime(order.createdAt);
    // Change currency from $ to ₹
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    
    // Use the actual isSynced field instead of checking id
    final bool isPendingSync = !order.isSynced;
    
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.transparent,
            colorScheme: ColorScheme.light(
              primary: primaryColor,
            ),
          ),
          child: ExpansionTile(
            tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            childrenPadding: EdgeInsets.only(left: 16, right: 16, bottom: 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bill header with order number and status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Invoice: ${order.orderNumber}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    // Use the actual syncStatus field instead of a ternary operator
                    _buildStatusBadge(order.syncStatus == "pending" ? 'Pending Sync' : 
                                      order.syncStatus == "failed" ? 'Sync Failed' : 'Synced'),
                  ],
                ),
                SizedBox(height: 6),
                // Date and time with proper timezone conversion
                Text(
                  'Date: ${dateTimeFormatted['date']} | Time: ${dateTimeFormatted['time']}',
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
                // Customer information
                SizedBox(height: 6),
                Text(
                  'Customer: ${order.user.name}',
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
                Text(
                  'Phone: ${order.phoneNumber}',
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
            subtitle: Padding(
              padding: EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${order.items.length} ${order.items.length == 1 ? 'item' : 'items'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: textSecondary,
                    ),
                  ),
                  Text(
                    currencyFormat.format(order.totalAmount),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            children: [
              Divider(height: 24, thickness: 1, color: borderColor),
              // Bill header for items
              Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(flex: 1, child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                    Expanded(flex: 2, child: Text('Price', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                    Expanded(flex: 2, child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                  ],
                ),
              ),
              ...order.items.map((item) => _buildOrderItem(item)),
              SizedBox(height: 16),
              // Bill footer with total
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Subtotal',
                          style: TextStyle(
                            fontSize: 14,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          currencyFormat.format(order.totalAmount),
                          style: TextStyle(
                            fontSize: 14,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Divider(height: 1, thickness: 1, color: borderColor),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          currencyFormat.format(order.totalAmount),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              Center(
                child: Text(
                  'Thank you for your purchase!',
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color badgeColor;
    Color textColor;
    
    switch (status.toLowerCase()) {
      case 'completed':
        badgeColor = successColor;
        textColor = successColor;
        break;
      case 'processing':
        badgeColor = warningColor;
        textColor = warningColor;
        break;
      case 'cancelled':
        badgeColor = errorColor;
        textColor = errorColor;
        break;
      case 'pending sync':
        badgeColor = warningColor;
        textColor = warningColor;
        break;
      case 'sync failed':
        badgeColor = errorColor;
        textColor = errorColor;
        break;
      case 'synced':
        badgeColor = successColor;
        textColor = successColor;
        break;
      default:
        badgeColor = accentColor;
        textColor = accentColor;
    }
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),  // Reduced padding
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),  // Slightly smaller radius
        border: Border.all(color: badgeColor.withOpacity(0.2), width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,  // Slightly smaller font
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildOrderItem(OrderItemData item) {
    // Change currency from $ to ₹
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: borderColor.withOpacity(0.5), width: 1)),
      ),
      child: Row(
        children: [
          // Product name and code
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: TextStyle(
                    fontSize: 14,
                    color: textPrimary,
                  ),
                ),
                Text(
                  item.productCode,
                  style: TextStyle(
                    fontSize: 12,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // Quantity
          Expanded(
            flex: 1,
            child: Text(
              '${item.quantity}',
              style: TextStyle(fontSize: 14, color: textPrimary),
              textAlign: TextAlign.center,
            ),
          ),
          // Unit price
          Expanded(
            flex: 2,
            child: Text(
              currencyFormat.format(item.unitPrice),
              style: TextStyle(fontSize: 14, color: textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
          // Total price
          Expanded(
            flex: 2,
            child: Text(
              currencyFormat.format(item.totalPrice),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _refreshAnimationController.dispose();
    super.dispose();
  }
}