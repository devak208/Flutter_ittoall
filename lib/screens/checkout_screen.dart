import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
// import 'package:image/image.dart' as img;
// import 'package:permission_handler/permission_handler.dart';
// import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
// import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../services/cart_service.dart';
import '../services/order_service.dart';
import '../models/order_models.dart';
import '../components/phone_input_field.dart';
import '../services/pdf_service.dart';
import '../services/pdf_template_service.dart';
import '../components/share_dialog.dart';
import '../services/bluetooth_printer_service.dart';
import '../main.dart'; // Import to access the global printer service
// import 'package:app_settings/app_settings.dart';

// Data structure for Bluetooth device
/*
class BluetoothDevice {
  final String name;
  final String macAddress;
  final bool isConnected;
  final int? rssi;

  BluetoothDevice({
    required this.name,
    required this.macAddress,
    this.isConnected = false,
    this.rssi,
  });

  factory BluetoothDevice.fromBluetoothInfo(BluetoothInfo info) {
    return BluetoothDevice(
      name: info.name ?? 'Unknown',
      macAddress: info.macAdress ?? '00:00:00:00:00:00',
      isConnected: false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'macAddress': macAddress,
      'isConnected': isConnected,
      'rssi': rssi,
    };
  }

  @override
  String toString() {
    return 'BluetoothDevice(name: $name, macAddress: $macAddress, isConnected: $isConnected)';
  }
}
*/

// Data structure for print job status
/*
enum PrintStatus {
  idle,
  connecting,
  connected,
  printing,
  success,
  error,
  disconnected
}

class PrintJob {
  final String id;
  final DateTime timestamp;
  final PrintStatus status;
  final String? errorMessage;
  final BluetoothDevice? printer;
  final double totalAmount;
  final int itemCount;

  PrintJob({
    required this.id,
    required this.timestamp,
    required this.status,
    this.errorMessage,
    this.printer,
    required this.totalAmount,
    required this.itemCount,
  });

  PrintJob copyWith({
    String? id,
    DateTime? timestamp,
    PrintStatus? status,
    String? errorMessage,
    BluetoothDevice? printer,
    double? totalAmount,
    int? itemCount,
  }) {
    return PrintJob(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      printer: printer ?? this.printer,
      totalAmount: totalAmount ?? this.totalAmount,
      itemCount: itemCount ?? this.itemCount,
    );
  }
}
*/

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final CartService cartService = CartService();
  bool _isLoading = false;
  final TextEditingController _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Add these variables to store PDF data
  Uint8List? _lastGeneratedPdfBytes;
  String? _lastGeneratedFileName;
  bool _invoiceGenerated = false;

  // Color constants
  static const Color primaryColor = Color(0xFF2D3748);
  static const Color accentColor = Color(0xFF4A5568);
  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);
  /*
  List<BluetoothDevice> _devices = [];
  String _statusMessage = '';
  bool _isSuccess = false;
  PrintJob? _currentPrintJob;
  BluetoothDevice? _selectedDevice;
  bool _isBluetoothEnabled = false;
  bool _isConnected = false;
  */

  @override
  void initState() {
    super.initState();
    _checkPrinterConnection();
    // _initBluetooth();
  }

  Future<void> _checkPrinterConnection() async {
    try {
      if (!printerService.isConnected) {
        await printerService.autoConnect();
      }
    } catch (e) {
      // Handle connection check errors
      print('Printer connection check error: $e');
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    // _disconnectPrinter(); // Commented out code
    super.dispose();
  }

  /*
  Future<void> _initBluetooth() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Initializing Bluetooth...';
      _isSuccess = false;
    });

    try {
      // Check if Bluetooth is enabled
      _isBluetoothEnabled = await PrintBluetoothThermal.bluetoothEnabled;
      
      if (!_isBluetoothEnabled) {
        setState(() {
          _statusMessage = 'Bluetooth is disabled. Please enable Bluetooth to continue.';
          _isSuccess = false;
          _isLoading = false;
        });
        return;
      }

      // Request necessary permissions
      await _requestBluetoothPermissions();

      // Get paired devices
      await _loadPairedDevices();

    } catch (e) {
      setState(() {
        _statusMessage = 'Error initializing Bluetooth: ${e.toString()}';
        _isSuccess = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadPairedDevices() async {
    try {
      final List<BluetoothInfo> devices = await PrintBluetoothThermal.pairedBluetooths;
      
      // Convert BluetoothInfo to our BluetoothDevice structure
      List<BluetoothDevice> bluetoothDevices = devices.map((info) {
        return BluetoothDevice.fromBluetoothInfo(info);
      }).toList();

      setState(() {
        _devices = bluetoothDevices;
        _isLoading = false;
        _statusMessage = bluetoothDevices.isEmpty
            ? 'No paired Bluetooth printers found. Please pair your printer first.'
            : 'Found ${bluetoothDevices.length} paired printer(s). Select one to print.';
        _isSuccess = bluetoothDevices.isNotEmpty;
      });
      
    } catch (e) {
      setState(() {
        _statusMessage = 'Error loading paired devices: ${e.toString()}';
        _isSuccess = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _requestBluetoothPermissions() async {
    try {
      // Request Bluetooth permissions based on Android version
      if (Theme.of(context).platform == TargetPlatform.android) {
        final Map<Permission, PermissionStatus> permissions = await [
          Permission.bluetoothConnect,
          Permission.bluetoothScan,
          Permission.bluetoothAdvertise,
        ].request();

        // Check if critical permissions are granted
        if (permissions[Permission.bluetoothConnect] == PermissionStatus.denied ||
            permissions[Permission.bluetoothConnect] == PermissionStatus.permanentlyDenied) {
          throw Exception('Bluetooth connect permission is required for printing');
        }
      }

    } catch (e) {
      debugPrint('Permission request error: $e');
      // Show error to user
      setState(() {
        _statusMessage = 'Bluetooth permissions required: ${e.toString()}';
        _isSuccess = false;
      });
    }
  }

  @override
  void dispose() {
    _disconnectPrinter();
    super.dispose();
  }

  Future<void> _disconnectPrinter() async {
    try {
      if (_isConnected) {
        await PrintBluetoothThermal.disconnect;
        _isConnected = false;
        debugPrint('Printer disconnected');
      }
    } catch (e) {
      debugPrint('Error disconnecting: $e');
    }
  }

  Future<void> _printReceipt(BluetoothDevice printer) async {
    if (_currentPrintJob?.status == PrintStatus.printing) {
      _showSnackBar('Print job already in progress...', backgroundColor: accentColor);
      return;
    }

    // Create print job
    _currentPrintJob = PrintJob(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      status: PrintStatus.connecting,
      printer: printer,
      totalAmount: cartService.totalPrice,
      itemCount: cartService.totalItems,
    );

    setState(() {
      _isLoading = true;
      _statusMessage = 'Connecting to ${printer.name}...';
      _isSuccess = false;
      _selectedDevice = printer;
    });

    try {
      // Disconnect any existing connection first
      await _disconnectPrinter();
      
      // Wait a bit for clean disconnection
      await Future.delayed(const Duration(milliseconds: 1000));
      
      // Test connection first
      debugPrint('Attempting to connect to: ${printer.macAddress}');
      
      // Connect to the selected printer with timeout
      bool connected = false;
      try {
        connected = await PrintBluetoothThermal.connect(
          macPrinterAddress: printer.macAddress,
        ).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            debugPrint('Connection timeout');
            return false;
          },
        );
      } catch (e) {
        debugPrint('Connection error: $e');
        connected = false;
      }

      if (!connected) {
        throw Exception('Failed to connect to ${printer.name}. Please ensure:\n'
            '• Printer is turned on and in pairing mode\n'
            '• Printer is within range (less than 10 meters)\n'
            '• No other device is connected to the printer\n'
            '• Try turning Bluetooth off and on again');
      }

      _isConnected = true;
      _currentPrintJob = _currentPrintJob!.copyWith(status: PrintStatus.connected);
      
      setState(() {
        _statusMessage = 'Connected to ${printer.name}! Generating receipt...';
      });

      // Small delay to ensure connection is stable
      await Future.delayed(const Duration(milliseconds: 500));

      // Generate and print receipt
      await _generateAndPrintReceipt();

      _currentPrintJob = _currentPrintJob!.copyWith(status: PrintStatus.success);
      
      setState(() {
        _isLoading = false;
        _statusMessage = 'Receipt printed successfully!';
        _isSuccess = true;
      });
      
      // Clear cart and navigate back
      cartService.clearCart();
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pop(context);
          _showSnackBar('Order completed successfully!', backgroundColor: successColor);
        }
      });

    } catch (e) {
      _currentPrintJob = _currentPrintJob!.copyWith(
        status: PrintStatus.error,
        errorMessage: e.toString(),
      );
      
      setState(() {
        _isLoading = false;
        _statusMessage = 'Print error: ${e.toString()}';
        _isSuccess = false;
        _selectedDevice = null;
      });
      
      // Disconnect on error
      await _disconnectPrinter();
      
      debugPrint('Print error: $e');
    }
  }

  Future<void> _generateAndPrintReceipt() async {
    setState(() {
      _statusMessage = 'Generating receipt...';
    });

    try {
      // Generate receipt content
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);

      List<int> bytes = [];

      // Add logo if available (optional)
      try {
        final ByteData data = await rootBundle.load('assets/logo.png');
        final Uint8List logoBytes = data.buffer.asUint8List();
        final img.Image? logo = img.decodeImage(logoBytes);
        if (logo != null) {
          final resizedLogo = img.copyResize(logo, width: 200);
          bytes += generator.image(resizedLogo);
          bytes += generator.feed(1);
        }
      } catch (e) {
        debugPrint('Logo not found: $e');
      }

      // Format date and time
      final now = DateTime.now();
      final dateStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      // Add header
      bytes += generator.text('Your Company Name', 
        styles: const PosStyles(
          align: PosAlign.center, 
          height: PosTextSize.size2,
          width: PosTextSize.size2,
          bold: true
        )
      );
      bytes += generator.text('123 Main Street', 
        styles: const PosStyles(align: PosAlign.center)
      );
      bytes += generator.text('Phone: +91 9876543210', 
        styles: const PosStyles(align: PosAlign.center)
      );
      bytes += generator.text('------------------------------');
      bytes += generator.text('RECEIPT', 
        styles: const PosStyles(
          align: PosAlign.center, 
          height: PosTextSize.size2,
          width: PosTextSize.size2,
          bold: true
        )
      );
      bytes += generator.text('Date: $dateStr');
      bytes += generator.text('Invoice #${_currentPrintJob?.id ?? DateTime.now().millisecondsSinceEpoch.toString().substring(5, 13)}');

      // Add items
      bytes += generator.text('------------------------------');
      bytes += generator.row([
        PosColumn(text: 'Item', width: 8, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Price', width: 4, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
      bytes += generator.text('------------------------------');

      for (var item in cartService.cartItems) {
        final total = item.price * item.quantity;
        bytes += generator.row([
          PosColumn(text: '${item.productName} x${item.quantity}', width: 8),
          PosColumn(text: '₹${total.toStringAsFixed(2)}', width: 4, styles: const PosStyles(align: PosAlign.right)),
        ]);
      }

      // Add total
      bytes += generator.text('------------------------------');
      bytes += generator.row([
        PosColumn(text: 'TOTAL', width: 8, styles: const PosStyles(height: PosTextSize.size2, width: PosTextSize.size2, bold: true)),
        PosColumn(text: '₹${cartService.totalPrice.toStringAsFixed(2)}', width: 4, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size2, width: PosTextSize.size2, bold: true)),
      ]);
      bytes += generator.text('Total Items: ${cartService.totalItems}');
      bytes += generator.text('------------------------------');
      bytes += generator.text('Thank you for your purchase!', 
        styles: const PosStyles(
          align: PosAlign.center, 
          height: PosTextSize.size2,
          bold: true
        )
      );
      bytes += generator.feed(3);
      bytes += generator.cut();

      setState(() {
        _statusMessage = 'Printing receipt...';
      });

      // Print the receipt in chunks to avoid buffer overflow
      debugPrint('Printing receipt, total bytes: ${bytes.length}');
      
      final printed = await PrintBluetoothThermal.writeBytes(bytes);
      
      if (!printed) {
        throw Exception('Failed to print receipt. Check if:\n'
            '• Printer has paper\n'
            '• Printer is still connected\n'
            '• Printer is ready to print');
      }

      debugPrint('Receipt printed successfully');

    } catch (e) {
      debugPrint('Print generation error: $e');
      throw Exception('Failed to generate/print receipt: ${e.toString()}');
    }
  }
  */

  void _showSnackBar(String message, {required Color backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showShareDialog() {
    if (_lastGeneratedPdfBytes != null && _lastGeneratedFileName != null) {
      showDialog(
        context: context,
        builder: (context) => ShareDialog(
          pdfBytes: _lastGeneratedPdfBytes!,
          fileName: _lastGeneratedFileName!,
        ),
      );
    }
  }



  /*
  Future<void> _openBluetoothSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
    } catch (e) {
      try {
        await AppSettings.openAppSettings();
      } catch (e2) {
        _showSnackBar('Could not open Bluetooth settings', backgroundColor: errorColor);
      }
    }
  }

  // Test connection method
  Future<bool> _testConnection(BluetoothDevice device) async {
    try {
      debugPrint('Testing connection to: ${device.macAddress}');
      
      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.macAddress,
      ).timeout(const Duration(seconds: 5));
      
      if (connected) {
        await Future.delayed(const Duration(milliseconds: 500));
        await PrintBluetoothThermal.disconnect;
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Connection test failed: $e');
      return false;
    }
  }
  */

  // Using global printer service instance from main.dart

  // Rename to better reflect its purpose
  void _saveOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // Use the global instance
    bool canPrint = printerService.isConnected;

    try {
      final now = DateTime.now();
      final invoiceId = now.millisecondsSinceEpoch.toString().substring(5, 13);
      
      // First check if can print and print the bill
      if (canPrint) {
        await printerService.printBill(
          invoiceId: invoiceId,
          date: now,
          customerPhone: _phoneController.text.trim(),
          items: cartService.cartItems,
          totalAmount: cartService.totalPrice,
        );
        _showSnackBar('Bill printed successfully!', backgroundColor: successColor);
      } else {
        // If not connected, try to auto-connect once more
        bool reconnected = await printerService.autoConnect();
        if (reconnected) {
          await printerService.printBill(
            invoiceId: invoiceId,
            date: now,
            customerPhone: _phoneController.text.trim(),
            items: cartService.cartItems,
            totalAmount: cartService.totalPrice,
          );
          _showSnackBar('Bill printed successfully!', backgroundColor: successColor);
        } else {
          _showSnackBar('Printer not connected. Configure in settings.', backgroundColor: accentColor);
        }
      }

      // After printing, save the order (e.g., API call)
      // Create bill data JSON
      final billData = {
        'invoice': {
          'id': invoiceId,
          'date': now.toIso8601String(),
          'status': 'Completed',
        },
        'company': {
          'name': 'Your Company Name',
          'address': '123 Main Street',
          'phone': '+91 9876543210',
        },
        'customer': {
          'phone': _phoneController.text.trim(),
        },
        'items': cartService.cartItems.map((item) => {
          'name': item.productName,
          'code': item.proCode,
          'price': item.price,
          'quantity': item.quantity,
        }).toList(),
        'summary': {
          'totalItems': cartService.totalItems,
          'totalAmount': cartService.totalPrice,
        },
      };

      final jsonString = jsonEncode(billData);
      debugPrint('===== BILL DATA JSON =====');
      debugPrint(jsonString);
      debugPrint('=========================');

      // Call the API to save order using OrderService
      final orderResponse = await OrderService.createOrder(
        phoneNumber: _phoneController.text.trim(),
        items: cartService.cartItems,
      );
      
      if (!orderResponse.success) {
        throw Exception('Failed to save order: ${orderResponse.message}');
      }

      // Generate PDF using the new modern template
      final pdfBytes = await PdfTemplateService.generateModernInvoice(
        invoiceId: invoiceId,
        date: now,
        phoneNumber: _phoneController.text.trim(),
        items: cartService.cartItems,
        totalAmount: cartService.totalPrice,
        status: 'Completed'
      );

      setState(() {
        _lastGeneratedPdfBytes = pdfBytes;
        _lastGeneratedFileName = 'invoice_$invoiceId.pdf';
        _invoiceGenerated = true;
        _isLoading = false;
      });

      _showSnackBar('Order saved successfully!', backgroundColor: successColor);

      cartService.clearCart();
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar('Error: ${e.toString()}', backgroundColor: errorColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Bill preview card
                          _buildBillPreviewCard(),
                          
                          const SizedBox(height: 24),
                          
                          // Only show phone input if invoice is not generated
                          if (!_invoiceGenerated) ...[  
                            Form(
                              key: _formKey,
                              child: PhoneInputField(
                                controller: _phoneController,
                                onChanged: (value) {
                                  // Optional: Add any state changes here if needed
                                },
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                          ],
                          
                          // If invoice is generated, show a message
                          if (_invoiceGenerated) ...[  
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: successColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: successColor),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: successColor),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Order Saved Successfully!',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: textPrimary,
                                          ),
                                        ),
                                        Text(
                                          'Your invoice is ready. You can now share or download it.',
                                          style: TextStyle(color: textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // Update button text and onPressed function
                          SizedBox(
                            width: double.infinity,
                            child: _invoiceGenerated 
                              ? ElevatedButton(
                                  onPressed: _showShareDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.share),
                                      SizedBox(width: 8),
                                      Text('Share/Download PDF'),
                                    ],
                                  ),
                                )
                              : ElevatedButton.icon(
                                  onPressed: _saveOrder,
                                  icon: const Icon(Icons.receipt),
                                  label: const Text('Save Order'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                          ),
                        ],
                      ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildBillPreviewCard() {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    final now = DateTime.now();
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');
    final invoiceId = DateTime.now().millisecondsSinceEpoch.toString().substring(5, 13);
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with invoice and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Invoice: #$invoiceId',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge('Processing'),
              ],
            ),
            const SizedBox(height: 6),
          Text(
            'Date: ${dateFormat.format(now)} | Time: ${timeFormat.format(now)}',
            style: const TextStyle(
              fontSize: 14,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          // Add customer section placeholder (will be filled when phone is entered)
          Text(
            'Customer: ${_phoneController.text.isEmpty ? "Not specified" : _phoneController.text}',
            style: const TextStyle(
              fontSize: 14,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 12),
            
            // Company info
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 40,
                  height: 40,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.store,
                        color: Colors.white,
                        size: 24,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Company Name',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        '123 Main Street',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                      Text(
                        'Phone: +91 9876543210',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24, thickness: 1, color: borderColor),
            
            // Items header
            const Padding(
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
            
            // Items list
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cartService.cartItems.length,
              itemBuilder: (context, index) {
                final item = cartService.cartItems[index];
                final total = item.price * item.quantity;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderColor.withOpacity(0.5), width: 1)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(
                                fontSize: 14,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              item.proCode,
                              style: const TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '${item.quantity}',
                          style: const TextStyle(fontSize: 14, color: textPrimary),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          currencyFormat.format(item.price),
                          style: const TextStyle(fontSize: 14, color: textPrimary),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          currencyFormat.format(total),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textPrimary),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            
            const SizedBox(height: 16),
            
            // Total section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Subtotal',
                        style: TextStyle(
                          fontSize: 14,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        currencyFormat.format(cartService.totalPrice),
                        style: const TextStyle(
                          fontSize: 14,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, thickness: 1, color: borderColor),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        currencyFormat.format(cartService.totalPrice),
                        style: const TextStyle(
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
            const SizedBox(height: 16),
            const Center(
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
        badgeColor = accentColor;
        textColor = accentColor;
        break;
      case 'cancelled':
        badgeColor = errorColor;
        textColor = errorColor;
        break;
      default:
        badgeColor = accentColor;
        textColor = accentColor;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),  // Reduced padding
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

  /*
  Widget _buildStatusMessage() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isSuccess
            ? successColor.withAlpha(26)
            : errorColor.withAlpha(26),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isSuccess ? successColor : errorColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isSuccess ? Icons.check_circle : Icons.error,
            color: _isSuccess ? successColor : errorColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMessage,
              style: TextStyle(
                fontSize: 14,
                color: _isSuccess ? successColor : errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrinterList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_devices.isEmpty) {
      return _buildNoPrintersCard();
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _devices.length,
      itemBuilder: (context, index) {
        final device = _devices[index];
        final isSelected = _selectedDevice?.macAddress == device.macAddress;
        
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? primaryColor : borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: ListTile(
            leading: Icon(
              Icons.print,
              color: isSelected ? primaryColor : textSecondary,
            ),
            title: Text(
              device.name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isSelected ? primaryColor : textPrimary,
              ),
            ),
            subtitle: Text(
              device.macAddress,
              style: const TextStyle(
                fontSize: 14,
                color: textSecondary,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Test connection button
                IconButton(
                  onPressed: _isLoading ? null : () async {
                    setState(() {
                      _statusMessage = 'Testing connection...';
                      _isLoading = true;
                    });
                    
                    final canConnect = await _testConnection(device);
                    
                    setState(() {
                      _isLoading = false;
                      _statusMessage = canConnect 
                          ? 'Connection test successful!'
                          : 'Connection test failed. Check printer.';
                      _isSuccess = canConnect;
                    });
                  },
                  icon: const Icon(Icons.bluetooth_searching),
                  tooltip: 'Test Connection',
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : () => _printReceipt(device),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading && isSelected
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Print'),
                ),
              ],
            ),
            onTap: _isLoading ? null : () => _printReceipt(device),
          ),
        );
      },
    );
  }

  Widget _buildNoPrintersCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(
              Icons.bluetooth_disabled,
              size: 48,
              color: textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No printers found',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please ensure:\n'
              '• Printer is turned on and in pairing mode\n'
              '• Printer is paired with your device\n'
              '• Bluetooth is enabled\n'
              '• Printer is within range',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _openBluetoothSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text('Settings'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    _initBluetooth();
                    _showSnackBar(
                      'Scanning for printers...',
                      backgroundColor: accentColor,
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Scan Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,   
                 ),
                ),
                )
              ],
            ),
          ]
            ),
          
        ),
        
      );


  }
  */
}