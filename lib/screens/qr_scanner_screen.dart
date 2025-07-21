import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/cart_service.dart';
import '../services/auth_service.dart';
import '../services/product_cache_service.dart';
import '../services/product_service.dart'; // Add this import
import '../models/product.dart'; // Add this import
import 'cart_screen.dart';
import 'sign_in_screen.dart';

class QRScannerScreen extends StatefulWidget {
  @override
  _QRScannerScreenState createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  String? scannedData;
  bool isScanning = true;
  bool isProcessing = false;
  String? statusMessage;
  Color? statusColor;
  final CartService cartService = CartService();

  // Theme colors - matching cart screen
  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);

  @override
  Widget build(BuildContext context) {
    // Calculate scan area based on the frame size
    final scanWindow = Rect.fromCenter(
      center: Offset(
        MediaQuery.of(context).size.width / 2,
        (MediaQuery.of(context).size.height - 100) / 2, // Adjust for top bar
      ),
      width: 280,
      height: 280,
    );
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Camera view (full screen)
            MobileScanner(
              controller: cameraController,
              onDetect: (capture) {
                if (isScanning && !isProcessing) {
                  final List<Barcode> barcodes = capture.barcodes;
                  if (barcodes.isNotEmpty) {
                    final barcode = barcodes.first;
                    if (barcode.rawValue != null) {
                      _handleBarcodeScanned(barcode.rawValue!);
                    }
                  }
                }
              },
              scanWindow: scanWindow,
            ),

            // Overlay with scanner frame and UI elements
            Container(
              width: double.infinity,
              height: double.infinity,
              child: Column(
                children: [
                  // Top bar
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back, color: Colors.white, size: 28),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text(
                          'Scan Product',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        AnimatedBuilder(
                          animation: cartService,
                          builder: (context, child) {
                            return Stack(
                              children: [
                                IconButton(
                                  icon: Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 28),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => CartScreen()),
                                    );
                                  },
                                ),
                                if (cartService.totalItems > 0)
                                  Positioned(
                                    right: 6,
                                    top: 6,
                                    child: Container(
                                      padding: EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: successColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      constraints: BoxConstraints(
                                        minWidth: 20,
                                        minHeight: 20,
                                      ),
                                      child: Text(
                                        '${cartService.totalItems}',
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
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  Spacer(),

                  // Scanner frame area
                  Container(
                    width: 280,
                    height: 280,
                    child: Stack(
                      children: [
                        // Scanner frame corners
                        ..._buildScannerCorners(),
                        
                        // Processing indicator
                        if (isProcessing)
                          Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(successColor),
                                    strokeWidth: 3,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    'Processing...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  SizedBox(height: 40),

                  // Instructions or status message
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 40),
                    child: statusMessage != null
                        ? _buildStatusMessage()
                        : _buildInstructions(),
                  ),

                  Spacer(),

                  // Bottom controls
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Flash toggle
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: IconButton(
                            icon: Icon(Icons.flash_off, color: Colors.white, size: 28),
                            onPressed: () {
                              cameraController.toggleTorch();
                            },
                          ),
                        ),
                        
                        // Center scan button
                        if (!isScanning)
                          Container(
                            decoration: BoxDecoration(
                              color: successColor,
                              borderRadius: BorderRadius.circular(35),
                            ),
                            child: IconButton(
                              icon: Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                              onPressed: _resumeScanning,
                              iconSize: 40,
                            ),
                          ),
                        
                        // Menu button
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: PopupMenuButton<String>(
                            icon: Icon(Icons.more_vert, color: Colors.white, size: 28),
                            color: Colors.white,
                            onSelected: (value) {
                              if (value == 'logout') {
                                _showLogoutDialog();
                              }
                            },
                            itemBuilder: (BuildContext context) {
                              return [
                                PopupMenuItem<String>(
                                  value: 'logout',
                                  child: Row(
                                    children: [
                                      Icon(Icons.logout, color: errorColor),
                                      SizedBox(width: 8),
                                      Text('Sign Out'),
                                    ],
                                  ),
                                ),
                              ];
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  // Sound feedback methods
  Future<void> _playSuccessSound() async {
    try {
      // Primary feedback: haptic
      HapticFeedback.lightImpact();
      
      // Secondary feedback: system notification sound
      // This will only work if the device has notification sounds enabled
      SystemSound.play(SystemSoundType.click);
    } catch (e) {
      print('Feedback error: $e');
    }
  }

  Future<void> _playErrorSound() async {
    try {
      // Primary feedback: stronger haptic for errors
      HapticFeedback.vibrate();
      
      // Secondary feedback: system alert sound  
      SystemSound.play(SystemSoundType.alert);
    } catch (e) {
      print('Feedback error: $e');
    }
  }

  List<Widget> _buildScannerCorners() {
    return [
      // Top-left corner
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: successColor, width: 4),
              top: BorderSide(color: successColor, width: 4),
            ),
          ),
        ),
      ),
      // Top-right corner
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: successColor, width: 4),
              top: BorderSide(color: successColor, width: 4),
            ),
          ),
        ),
      ),
      // Bottom-left corner
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: successColor, width: 4),
              bottom: BorderSide(color: successColor, width: 4),
            ),
          ),
        ),
      ),
      // Bottom-right corner
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: successColor, width: 4),
              bottom: BorderSide(color: successColor, width: 4),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildInstructions() {
    return Column(
      children: [
        Icon(
          Icons.qr_code_scanner,
          size: 48,
          color: Colors.white.withOpacity(0.8),
        ),
        SizedBox(height: 16),
        Text(
          'Position the QR code within the frame',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'The camera will automatically scan when a code is detected',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.7),
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStatusMessage() {
    IconData icon;
    if (statusColor == successColor) {
      icon = Icons.check_circle;
    } else if (statusColor == errorColor) {
      icon = Icons.error_outline;
    } else {
      icon = Icons.info_outline;
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor?.withOpacity(0.1) ?? Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor ?? Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 48,
            color: statusColor ?? Colors.white,
          ),
          SizedBox(height: 12),
          Text(
            statusMessage ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (statusColor == successColor || statusColor == errorColor) ...[
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _resumeScanning,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: textPrimary,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Continue Scanning'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleBarcodeScanned(String barcode) async {
    setState(() {
      scannedData = barcode;
      isScanning = false;
      isProcessing = true;
      statusMessage = null;
    });

    try {
      // Try to find the product by code from local cache
      final product = ProductCacheService.instance.getProductByCode(barcode);
      
      if (product != null) {
        // Product found in cache
        
        // Check if product already exists in cart
       bool isNewProduct = await cartService.addProductFromCache(product);

        
        // Play success sound
        _playSuccessSound();
        
        setState(() {
          isProcessing = false;
          if (isNewProduct) {
            statusMessage = '${product.productName}\nAdded to cart successfully!';
            statusColor = successColor;
          } else {
            statusMessage = '${product.productName}\nQuantity updated in cart!';
            statusColor = successColor;
          }
        });
        
        // Auto resume scanning after 2 seconds
        Future.delayed(Duration(seconds: 1), () {
          if (mounted) {
            _resumeScanning();
          }
        });
        
      } else {
        // Product not found in local cache
        setState(() {
          isProcessing = false;
          statusMessage = 'Product not found!\nCode: $barcode\n\nThis product is not in our database.';
          statusColor = errorColor;
        });
        
        // Play error sound
        _playErrorSound();
        
        // Show error for longer duration
        Future.delayed(Duration(seconds: 3), () {
          if (mounted && statusColor == errorColor) {
            _resumeScanning();
          }
        });
      }
    } catch (e) {
      print('Error processing scanned product: $e');
      setState(() {
        isProcessing = false;
        statusMessage = 'Error scanning product!\nPlease try again.';
        statusColor = errorColor;
      });
      
      // Auto resume scanning after error
      Future.delayed(Duration(seconds: 2), () {
        if (mounted) {
          _resumeScanning();
        }
      });
    }
  }

  void _resumeScanning() {
    setState(() {
      isScanning = true;
      isProcessing = false;
      scannedData = null;
      statusMessage = null;
      statusColor = null;
    });
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.logout, color: errorColor),
            SizedBox(width: 12),
            Text('Sign Out'),
          ],
        ),
        content: Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await AuthService.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => SignInScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: errorColor,
              foregroundColor: Colors.white,
            ),
            child: Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
