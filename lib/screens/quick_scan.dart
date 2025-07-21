import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/cart_service.dart';
import '../services/product_cache_service.dart';
import '../models/product.dart';
import 'cart_screen.dart';

class QRScannerWithQuantityScreen extends StatefulWidget {
  @override
  State<QRScannerWithQuantityScreen> createState() => _QRScannerWithQuantityScreenState();
}

class _QRScannerWithQuantityScreenState extends State<QRScannerWithQuantityScreen> {
  final MobileScannerController cameraController = MobileScannerController();
  final CartService cartService = CartService();
  bool isScanning = true;
  bool isProcessing = false;
  String? statusMessage;
  Color? statusColor;

  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);
  static const Color textPrimary = Color(0xFF2D3748);

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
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
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) async {
              if (isScanning && !isProcessing) {
                if (capture.barcodes.isNotEmpty) {
                  final barcode = capture.barcodes.first;
                  if (barcode.rawValue != null) {
                    _handleBarcodeScanned(barcode.rawValue!);
                  }
                }
              }
            },
            scanWindow: scanWindow,
          ),

          // FIXED SECTION BELOW 👇
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          _buildTopBar(),
                          Spacer(),
                          _buildScannerFrame(),
                          SizedBox(height: 40),
                          Container(
                            margin: EdgeInsets.symmetric(horizontal: 40),
                            child: statusMessage != null
                                ? _buildStatusMessage()
                                : _buildInstructions(),
                          ),
                          Spacer(),
                          _buildBottomControls(),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // FIXED SECTION ENDS 👆
        ],
      ),
    ),
  );
}


  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          Text(
            'Scan with Quantity',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
          ),
          AnimatedBuilder(
            animation: cartService,
            builder: (context, child) {
              return Stack(
                children: [
                  IconButton(
                    icon: Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 28),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => CartScreen()));
                    },
                  ),
                  if (cartService.totalItems > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(color: successColor, borderRadius: BorderRadius.circular(12)),
                        constraints: BoxConstraints(minWidth: 20, minHeight: 20),
                        child: Text(
                          '${cartService.totalItems}',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildScannerFrame() {
    return Container(
      width: 280,
      height: 280,
      child: Stack(
        children: [
          ..._buildScannerCorners(),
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
                    Text('Processing...', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildScannerCorners() {
    return [
      _corner(top: 0, left: 0),
      _corner(top: 0, right: 0),
      _corner(bottom: 0, left: 0),
      _corner(bottom: 0, right: 0),
    ];
  }

  Widget _corner({double? top, double? left, double? right, double? bottom}) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border(
            left: left != null ? BorderSide(color: successColor, width: 4) : BorderSide.none,
            top: top != null ? BorderSide(color: successColor, width: 4) : BorderSide.none,
            right: right != null ? BorderSide(color: successColor, width: 4) : BorderSide.none,
            bottom: bottom != null ? BorderSide(color: successColor, width: 4) : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Column(
      children: [
        Icon(Icons.qr_code_scanner, size: 48, color: Colors.white.withOpacity(0.8)),
        SizedBox(height: 16),
        Text(
          'Position the QR code within the frame',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w500),
        ),
        SizedBox(height: 8),
        Text(
          'Enter quantity after scanning',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7)),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStatusMessage() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor?.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor ?? Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle, size: 48, color: statusColor),
          SizedBox(height: 12),
          Text(
            statusMessage ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.white),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _resumeScanning,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: textPrimary,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text('Continue Scanning'),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(Icons.flash_on, color: Colors.white, size: 28),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
    );
  }

  Future<void> _handleBarcodeScanned(String barcode) async {
    setState(() {
      isScanning = false;
      isProcessing = true;
      statusMessage = null;
    });

    try {
      final product = ProductCacheService.instance.getProductByCode(barcode);

      if (product == null) {
        _setError('Product not found!\nCode: $barcode');
        return;
      }

      int? quantity = await _showQuantityDialog(product);
      if (quantity == null || quantity <= 0) {
        _setError('Invalid quantity.');
        return;
      }

      bool isNew = await cartService.addProductWithQuantity(product, quantity);
      await HapticFeedback.lightImpact();

      setState(() {
        statusColor = successColor;
        statusMessage = isNew
            ? '${product.productName} added with quantity $quantity'
            : '${product.productName} updated (+$quantity)';
        isProcessing = false;
      });

      Future.delayed(Duration(seconds: 2), _resumeScanning);
    } catch (e) {
      _setError('Something went wrong.');
    }
  }

Future<int?> _showQuantityDialog(Product product) async {
  final controller = TextEditingController();
  int? quantity;

  return await showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.white,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                top: 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: 100,
                  maxHeight: constraints.maxHeight * 0.9,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                        child: Row(
                          children: [
                            Icon(Icons.confirmation_num_outlined, color: Color(0xFF2D3748)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Enter Quantity',
                                style: TextStyle(
                                  color: Color(0xFF2D3748),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            Text(
                              product.productName ?? '',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF718096),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 16),
                            TextField(
                              controller: controller,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              style: TextStyle(
                                color: Color(0xFF2D3748),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e.g. 2',
                                filled: true,
                                fillColor: Color(0xFFF7FAFC),
                                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                hintStyle: TextStyle(color: Color(0xFFCBD5E0)),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Color(0xFFE2E8F0)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Color(0xFF4A5568), width: 1.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Spacer(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Color(0xFF718096),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: () {
                                final input = controller.text.trim();
                                quantity = int.tryParse(input);
                                if (quantity != null && quantity! > 0) {
                                  Navigator.pop(context, quantity);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF2D3748),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              child: Text(
                                'Add',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}


  
  void _setError(String msg) {
    setState(() {
      statusMessage = msg;
      statusColor = errorColor;
      isProcessing = false;
    });
    Future.delayed(Duration(seconds: 3), _resumeScanning);
  }

  void _resumeScanning() {
    setState(() {
      isScanning = true;
      isProcessing = false;
      statusMessage = null;
      statusColor = null;
    });
  }
}
