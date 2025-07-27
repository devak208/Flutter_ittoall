import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cart_service.dart';
import '../models/product.dart';

// Add the CompanyInfo class at the top level, after imports
class CompanyInfo {
  static const String name = 'Your Company Name';
  static const String address = '123 Main Street';
  static const String phone = '+91 9876543210';
}

class BluetoothPrinterService {
  static final BluetoothPrinterService _instance = BluetoothPrinterService._internal();
  factory BluetoothPrinterService() => _instance;
  BluetoothPrinterService._internal();

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeCharacteristic;
  bool _isConnected = false;
  StreamSubscription<BluetoothAdapterState>? _bluetoothStateSubscription;

  // Getters
  bool get isConnected => _isConnected;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  // Initialize the service
  Future<void> initialize() async {
    // Monitor Bluetooth state changes
    _bluetoothStateSubscription = FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.off) {
        disconnect();
      }
    });
  }

  // Check if Bluetooth is enabled
  Future<bool> isBluetoothEnabled() async {
    final state = await FlutterBluePlus.adapterState.first;
    return state == BluetoothAdapterState.on;
  }

  // Request Bluetooth permissions
  Future<bool> requestPermissions() async {
    try {
      Map<Permission, PermissionStatus> statuses = await [
        Permission.bluetooth,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.location,
      ].request();

      return statuses[Permission.bluetoothConnect] == PermissionStatus.granted &&
             statuses[Permission.bluetoothScan] == PermissionStatus.granted;
    } catch (e) {
      print('Error requesting permissions: $e');
      return false;
    }
  }

  // Get list of bonded devices
  Future<List<BluetoothDevice>> getBondedDevices() async {
    try {
      List<BluetoothDevice> devices = await FlutterBluePlus.bondedDevices;
      return devices.where((device) => device.platformName.isNotEmpty).toList();
    } catch (e) {
      print('Error getting bonded devices: $e');
      return [];
    }
  }

  // Get list of potential printer devices (filtered)
  Future<List<BluetoothDevice>> getPrinterDevices() async {
    try {
      List<BluetoothDevice> devices = await FlutterBluePlus.bondedDevices;
      
      // Filter devices that are likely to be printers
      List<BluetoothDevice> printerDevices = devices.where((device) {
        if (device.platformName.isEmpty) return false;
        
        String deviceName = device.platformName.toLowerCase();
        
        // Common printer name patterns
        List<String> printerKeywords = [
          'printer', 'print', 'thermal', 'pos', 'receipt', 'label',
          'zebra', 'epson', 'brother', 'canon', 'hp', 'samsung',
          'bluetooth printer', 'bt printer', 'mobile printer',
          'portable printer', 'mini printer', 'pocket printer'
        ];
        
        // Check if device name contains any printer keywords
        for (String keyword in printerKeywords) {
          if (deviceName.contains(keyword)) {
            return true;
          }
        }
        
        return false;
      }).toList();
      
      return printerDevices;
    } catch (e) {
      print('Error getting printer devices: $e');
      return [];
    }
  }

  // Connect to a specific device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      if (_isConnected) {
        await disconnect();
      }

      await device.connect(timeout: const Duration(seconds: 10));
      
      // Discover services
      List<BluetoothService> services = await device.discoverServices();
      
      // Find a suitable characteristic for writing (usually Serial Port Profile)
      for (BluetoothService service in services) {
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          if (characteristic.properties.write || characteristic.properties.writeWithoutResponse) {
            _writeCharacteristic = characteristic;
            break;
          }
        }
        if (_writeCharacteristic != null) break;
      }
      
      if (_writeCharacteristic == null) {
        await device.disconnect();
        throw Exception('No writable characteristic found');
      }
      
      _connectedDevice = device;
      _isConnected = true;
      
      // Save device address to preferences
      await _saveDeviceAddress(device.remoteId.str);
      
      return true;
    } catch (e) {
      print('Error connecting to device: $e');
      _isConnected = false;
      _connectedDevice = null;
      _writeCharacteristic = null;
      return false;
    }
  }

  // Test connection to a device
  Future<bool> testConnection(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 5));
      await device.disconnect();
      return true;
    } catch (e) {
      print('Connection test failed: $e');
      return false;
    }
  }

  // Disconnect from current device
  Future<void> disconnect() async {
    try {
      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
      }
      _isConnected = false;
      _connectedDevice = null;
      _writeCharacteristic = null;
    } catch (e) {
      print('Error disconnecting: $e');
    }
  }

  // Auto-connect to saved device
  Future<bool> autoConnect() async {
    try {
      String? savedAddress = await _getSavedDeviceAddress();
      if (savedAddress == null) return false;

      List<BluetoothDevice> devices = await getBondedDevices();
      BluetoothDevice? device;
      
      try {
        device = devices.firstWhere((d) => d.remoteId.str == savedAddress);
      } catch (e) {
        device = null;
      }

      if (device != null) {
        return await connectToDevice(device);
      }
      return false; // Add this line to handle when device is null
    } catch (e) {
      print('Error auto-connecting: $e');
    }
    return false;
  }

  // Print bill data
  Future<bool> printBill({
    required String invoiceId,
    required DateTime date,
    required String customerPhone,
    required List<Product> items,
    required double totalAmount,
    String companyName = 'Your Company Name',
    String companyAddress = '123 Main Street',
    String companyPhone = '+91 9876543210',
  }) async {
    if (!_isConnected || _writeCharacteristic == null) {
      throw Exception('Printer not connected');
    }

    try {
      String printData = _formatBillData(
        invoiceId: invoiceId,
        date: date,
        customerPhone: customerPhone,
        items: items,
        totalAmount: totalAmount,
        companyName: companyName,
        companyAddress: companyAddress,
        companyPhone: companyPhone,
      );

      // Convert string to bytes
      List<int> bytes = utf8.encode(printData);
      
      // Split data into chunks if it's too large
      const int chunkSize = 20; // MTU size is usually 23, so 20 is safe
      for (int i = 0; i < bytes.length; i += chunkSize) {
        int end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        List<int> chunk = bytes.sublist(i, end);
        
        // Add retry mechanism for write operation
        int retryCount = 0;
        bool writeSuccess = false;
        while (retryCount < 3 && !writeSuccess) {
          try {
            await _writeCharacteristic!.write(chunk, withoutResponse: true);
            writeSuccess = true;
          } catch (e) {
            retryCount++;
            print('Write retry $retryCount: $e');
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }
        
        if (!writeSuccess) {
          throw Exception('Failed to write data to printer after multiple attempts');
        }
        
        // Small delay between chunks to prevent overwhelming the device
        await Future.delayed(const Duration(milliseconds: 50));
      }

      return true;
    } catch (e) {
      print('Error printing bill: $e');
      throw Exception('Failed to print: ${e.toString()}');
    }
  }

  // Format bill data for thermal printer
  String _formatBillData({
    required String invoiceId,
    required DateTime date,
    required String customerPhone,
    required List<Product> items,
    required double totalAmount,
    String companyName = '',
    String companyAddress = '',
    String companyPhone = '',
  }) {
    final buffer = StringBuffer();
  
    // Import company info
    companyName = companyName.isEmpty ? CompanyInfo.name : companyName;
    companyAddress = companyAddress.isEmpty ? CompanyInfo.address : companyAddress;
    companyPhone = companyPhone.isEmpty ? CompanyInfo.phone : companyPhone;
  
    // ESC/POS commands for formatting
    const String initPrinter = '\x1B\x40'; // Initialize
    const String setCharsetUSA = '\x1B\x74\x00'; // Character table to USA (to prevent Chinese glyphs)
    const String centerAlign = '\x1B\x61\x01';
    const String leftAlign = '\x1B\x61\x00';
    const String boldOn = '\x1B\x45\x01';
    const String boldOff = '\x1B\x45\x00';
    const String cutPaper = '\x1D\x56\x42\x00';
    const String lineFeed = '\x0A';
    
    // Create dotted line separator
    const String dottedLine = '................................';
  
    buffer.write(initPrinter);
    buffer.write(setCharsetUSA);
    
    // Add initial spacing
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Header - Company Info with better spacing
    buffer.write(centerAlign);
    buffer.write(boldOn);
    buffer.write(companyName);
    buffer.write(lineFeed);
    buffer.write(boldOff);
    buffer.write(companyAddress);
    buffer.write(lineFeed);
    buffer.write(companyPhone);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(dottedLine);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
  
    // Invoice Info with proper spacing
    buffer.write(leftAlign);
    buffer.write(boldOn);
    buffer.write('INVOICE');
    buffer.write(lineFeed);
    buffer.write(boldOff);
    buffer.write(lineFeed);
    buffer.write('Invoice #: ');
    buffer.write(invoiceId);
    buffer.write(lineFeed);
    buffer.write('Date: ');
    buffer.write(_formatDate(date));
    buffer.write(lineFeed);
    buffer.write('Customer: ');
    buffer.write(customerPhone);
    buffer.write(lineFeed);
    buffer.write('Powered BY : ITtoALL ');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(dottedLine);
    buffer.write(lineFeed);
  
    // Items header
    buffer.write(boldOn);
    buffer.write('Item            Qty   Price');
    buffer.write(lineFeed);
    buffer.write(boldOff);
    buffer.write(dottedLine);
    buffer.write(lineFeed);
  
    // Items list
    for (var item in items) {
      // Truncate item name if too long
      String itemName = item.productName.length > 15 
          ? item.productName.substring(0, 15) 
          : item.productName;
      
      // Calculate total price for this item
      double itemTotal = item.price * item.quantity;
      
      // Format item line with proper alignment
      String itemLine = itemName.padRight(16);
      itemLine += item.quantity.toString().padLeft(3);
      itemLine += '   Rs.';
      itemLine += itemTotal.toStringAsFixed(2).padLeft(6);
      buffer.write(itemLine);
      buffer.write(lineFeed);
    }
    
    buffer.write(dottedLine);
    buffer.write(lineFeed);
    
    // Total section
    int totalItems = items.fold(0, (sum, item) => sum + item.quantity);
    buffer.write(boldOn);
    buffer.write('Total Items: $totalItems');
    buffer.write(lineFeed);
    buffer.write('TOTAL: Rs.${totalAmount.toStringAsFixed(2)}');
    buffer.write(lineFeed);
    buffer.write(boldOff);
    buffer.write(dottedLine);
    buffer.write(lineFeed);
  
    // Footer
    buffer.write(centerAlign);
    buffer.write('Thank you for your purchase!');
    buffer.write(lineFeed);
    buffer.write('- Powered by ${CompanyInfo.name}');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
  
    buffer.write(cutPaper); // Cut paper
  
    return buffer.toString();
  }

  // Test print method to verify printer connection
  Future<bool> testPrint() async {
    if (!isConnected) {
      throw Exception('Printer not connected, configure in settings properly');
    }

    try {
      final testData = _formatTestData();
      
      // Convert string to bytes
      List<int> bytes = utf8.encode(testData);
      
      // Split data into chunks if it's too large
      const int chunkSize = 20; // MTU size is usually 23, so 20 is safe
      for (int i = 0; i < bytes.length; i += chunkSize) {
        int end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        List<int> chunk = bytes.sublist(i, end);
        
        await _writeCharacteristic!.write(chunk, withoutResponse: true);
        
        // Small delay between chunks to prevent overwhelming the device
        await Future.delayed(const Duration(milliseconds: 50));
      }

      return true;
    } catch (e) {
      print('Error in test print: $e');
      throw Exception('Test print failed: ${e.toString()}');
    }
  }

  // Format test data for thermal printer with improved spacing
  String _formatTestData() {
    final buffer = StringBuffer();
    
    // ESC/POS commands for formatting
    const String initPrinter = '\x1B\x40'; // Initialize printer
    const String centerAlign = '\x1B\x61\x01'; // Center alignment
    const String leftAlign = '\x1B\x61\x00'; // Left alignment
    const String boldOn = '\x1B\x45\x01'; // Bold on
    const String boldOff = '\x1B\x45\x00'; // Bold off
    const String doubleHeight = '\x1B\x21\x10'; // Double height
    const String normalSize = '\x1B\x21\x00'; // Normal size
    const String cutPaper = '\x1D\x56\x42\x00'; // Cut paper
    const String lineFeed = '\x0A'; // Line feed
    
    buffer.write(initPrinter);
    
    // Set character table to USA (CP437) to prevent Chinese glyphs
    const String charsetCommand = '\x1B\x74\x00';
    buffer.write(charsetCommand);
    
    // Add initial spacing
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Test print header with professional layout
    buffer.write(centerAlign);
    buffer.write(boldOn);
    buffer.write(doubleHeight);
    buffer.write('TEST PRINTER');
    buffer.write(lineFeed);
    buffer.write(normalSize);
    buffer.write(boldOff);
    buffer.write(lineFeed);
    buffer.write('================================');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Test content with proper spacing
    buffer.write(leftAlign);
    buffer.write(boldOn);
    buffer.write('Connection Test Report');
    buffer.write(boldOff);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('Date: ${_formatDate(DateTime.now())}');
    buffer.write(lineFeed);
    buffer.write('Status: Connected Successfully');
    buffer.write(lineFeed);
    buffer.write('Device: Thermal Printer');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('================================');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Test pattern with spacing
    buffer.write(centerAlign);
    buffer.write(boldOn);
    buffer.write('Print Quality Test');
    buffer.write(boldOff);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(leftAlign);
    buffer.write('Alphabet: ABCDEFGHIJKLMNOPQRSTUVWXYZ');
    buffer.write(lineFeed);
    buffer.write('Numbers:  0123456789');
    buffer.write(lineFeed);
    buffer.write('Symbols:  !@#\$%^&*()_+-=[]{}|;:,.<>?');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('================================');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Alignment test
    buffer.write(centerAlign);
    buffer.write('Center Alignment Test');
    buffer.write(lineFeed);
    buffer.write(leftAlign);
    buffer.write('Left Alignment Test');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('================================');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    // Footer with spacing
    buffer.write(centerAlign);
    buffer.write(boldOn);
    buffer.write('Test Print Successful!');
    buffer.write(boldOff);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('Your printer is working correctly.');
    buffer.write(lineFeed);
    buffer.write('All functions are operational.');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write('- Professional Printing System');
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    buffer.write(lineFeed);
    
    buffer.write(cutPaper);
    
    return buffer.toString();
  }

  // Format date for printing
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Save device address to preferences
  Future<void> _saveDeviceAddress(String address) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bt_printer_address', address);
  }

  // Get saved device address
  Future<String?> _getSavedDeviceAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('bt_printer_address');
  }

  // Clear saved device address
  Future<void> clearSavedDevice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bt_printer_address');
  }

  // Dispose resources
  void dispose() {
    _bluetoothStateSubscription?.cancel();
    disconnect();
  }
}
