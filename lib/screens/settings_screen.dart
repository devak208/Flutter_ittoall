import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../services/bluetooth_printer_service.dart';
import '../main.dart'; // Import to access the global printer service

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  BluetoothPrinterService get _printerService => printerService;
  
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _isLoading = false;
  bool _isScanning = false;
  String _statusMessage = '';
  bool _isSuccess = false;
  bool _bluetoothEnabled = false;

  // Clean slate color scheme for professional UI
  static const Color primaryColor = Color(0xFF334155);      // Slate 700
  static const Color accentColor = Color(0xFF475569);       // Slate 600
  static const Color backgroundColor = Color(0xFFF8FAFC);   // Slate 50
  static const Color cardColor = Colors.white;              // Pure white
  static const Color textPrimary = Color(0xFF0F172A);       // Slate 900
  static const Color textSecondary = Color(0xFF64748B);     // Slate 500
  static const Color borderColor = Color(0xFFE2E8F0);       // Slate 200
  static const Color successColor = Color(0xFF10B981);      // Emerald 500
  static const Color errorColor = Color(0xFFEF4444);        // Red 500
  static const Color highlightColor = Color(0xFFF1F5F9);    // Slate 100
  static const Color surfaceColor = Color(0xFFF8FAFC);      // Slate 50

  @override
  void initState() {
    super.initState();
    _initializeSettings();
  }

  Future<void> _initializeSettings() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Initializing Bluetooth settings...';
    });

    try {
      // Initialize the printer service
      await _printerService.initialize();
      
      // Check if Bluetooth is enabled
      _bluetoothEnabled = await _printerService.isBluetoothEnabled();
      
      if (!_bluetoothEnabled) {
        setState(() {
          _statusMessage = 'Bluetooth is disabled. Please enable Bluetooth to continue.';
          _isSuccess = false;
          _isLoading = false;
        });
        // Show dialog to enable Bluetooth
        _showBluetoothEnableDialog();
        return;
      }

      // Request necessary permissions
      bool permissionsGranted = await _printerService.requestPermissions();
      if (!permissionsGranted) {
        setState(() {
          _statusMessage = 'Bluetooth permissions are required for printer connectivity.';
          _isSuccess = false;
          _isLoading = false;
        });
        return;
      }

      // Load bonded devices
      await _loadBondedDevices();

      // Try to auto-connect to saved device
      bool autoConnected = await _printerService.autoConnect();
      if (autoConnected) {
        setState(() {
          _selectedDevice = _printerService.connectedDevice;
          _statusMessage = 'Connected to ${_selectedDevice?.name ?? 'Unknown Device'}';
          _isSuccess = true;
        });
      }

    } catch (e) {
      setState(() {
        _statusMessage = 'Error initializing settings: $e';
        _isSuccess = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadBondedDevices() async {
    try {
      // Check if Bluetooth is enabled first
      bool bluetoothEnabled = await _printerService.isBluetoothEnabled();
      if (!bluetoothEnabled) {
        setState(() {
          _statusMessage = 'Bluetooth is disabled. Please enable Bluetooth to continue.';
          _isSuccess = false;
          _isLoading = false;
        });
        _showBluetoothEnableDialog();
        return;
      }

      // Try to get printer devices first
      List<BluetoothDevice> printerDevices = await _printerService.getPrinterDevices();
      
      if (printerDevices.isNotEmpty) {
        setState(() {
          _devices = printerDevices;
          _isLoading = false;
          _statusMessage = 'Found ${printerDevices.length} printer device(s). Select a printer to connect.';
          _isSuccess = true;
        });
      } else {
        // Fallback to all bonded devices if no printers found
        List<BluetoothDevice> allDevices = await _printerService.getBondedDevices();
        setState(() {
          _devices = allDevices;
          _isLoading = false;
          _statusMessage = allDevices.isEmpty
              ? 'No paired Bluetooth devices found. Please pair your printer first.'
              : 'No printers found. Showing all ${allDevices.length} paired device(s). Select your printer to connect.';
          _isSuccess = allDevices.isNotEmpty;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error loading devices: $e';
        _isSuccess = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Connecting to ${device.name}...';
      _isSuccess = false;
    });

    try {
      bool connected = await _printerService.connectToDevice(device);
      
      setState(() {
        _isLoading = false;
        if (connected) {
          _selectedDevice = device;
          _statusMessage = 'Successfully connected to ${device.name}';
          _isSuccess = true;
        } else {
          _statusMessage = 'Failed to connect to ${device.name}';
          _isSuccess = false;
        }
      });

      if (connected) {
        _showSnackBar('Connected to ${device.name}', backgroundColor: successColor);
      } else {
        _showSnackBar('Failed to connect to ${device.name}', backgroundColor: errorColor);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Connection error: $e';
        _isSuccess = false;
      });
      _showSnackBar('Connection error: $e', backgroundColor: errorColor);
    }
  }

  Future<void> _testConnection(BluetoothDevice device) async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Testing connection to ${device.name}...';
    });

    try {
      bool canConnect = await _printerService.testConnection(device);
      
      setState(() {
        _isLoading = false;
        _statusMessage = canConnect 
            ? 'Connection test successful for ${device.name}'
            : 'Connection test failed for ${device.name}';
        _isSuccess = canConnect;
      });

      _showSnackBar(
        canConnect ? 'Test successful' : 'Test failed',
        backgroundColor: canConnect ? successColor : errorColor,
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Test error: $e';
        _isSuccess = false;
      });
      _showSnackBar('Test error: $e', backgroundColor: errorColor);
    }
  }

  Future<void> _disconnectDevice() async {
    if (_selectedDevice == null) return;

    setState(() {
      _isLoading = true;
      _statusMessage = 'Disconnecting from ${_selectedDevice!.name}...';
    });

    try {
      await _printerService.disconnect();
      setState(() {
        _selectedDevice = null;
        _isLoading = false;
        _statusMessage = 'Disconnected successfully';
        _isSuccess = true;
      });
      _showSnackBar('Disconnected successfully', backgroundColor: successColor);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Disconnect error: $e';
        _isSuccess = false;
      });
      _showSnackBar('Disconnect error: $e', backgroundColor: errorColor);
    }
  }

  Future<void> _clearSavedDevice() async {
    try {
      await _printerService.clearSavedDevice();
      await _printerService.disconnect();
      setState(() {
        _selectedDevice = null;
        _statusMessage = 'Saved device cleared';
        _isSuccess = true;
      });
      _showSnackBar('Saved device cleared', backgroundColor: successColor);
    } catch (e) {
      _showSnackBar('Error clearing saved device: $e', backgroundColor: errorColor);
    }
  }

  Future<void> _printTestPage() async {
    if (!_printerService.isConnected) {
      _showSnackBar(
        'Printer not connected. Please connect a printer first.',
        backgroundColor: errorColor,
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Printing test page...';
    });

    try {
      await _printerService.testPrint();
      if (mounted) { // Check if widget is still mounted
        setState(() {
          _statusMessage = 'Test page printed successfully!';
          _isSuccess = true;
        });
        _showSnackBar('Test page printed successfully!', backgroundColor: successColor);
      }
    } catch (e) {
      if (mounted) { // Check if widget is still mounted
        setState(() {
          _statusMessage = 'Failed to print test page: $e';
          _isSuccess = false;
        });
        _showSnackBar('Failed to print test page: $e', backgroundColor: errorColor);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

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

  void _showBluetoothEnableDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon container
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.bluetooth_outlined,
                    color: primaryColor,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Title
                const Text(
                  'Enable Bluetooth',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Description
                const Text(
                  'Bluetooth is required to connect and communicate with your printer. Please enable Bluetooth to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop(); // Go back to previous screen
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _enableBluetooth();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Enable',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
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
      },
    );
  }

  Future<void> _enableBluetooth() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Enabling Bluetooth...';
    });

    try {
      // Turn on Bluetooth
      await FlutterBluePlus.turnOn();
      
      // Wait a moment for Bluetooth to initialize
      await Future.delayed(const Duration(seconds: 2));
      
      // Check if Bluetooth is now enabled
      bool enabled = await _printerService.isBluetoothEnabled();
      
      if (enabled) {
        setState(() {
          _bluetoothEnabled = true;
          _statusMessage = 'Bluetooth enabled successfully';
          _isSuccess = true;
        });
        
        // Request permissions and load devices
        bool permissionsGranted = await _printerService.requestPermissions();
        if (permissionsGranted) {
          await _loadBondedDevices();
        } else {
          setState(() {
            _statusMessage = 'Bluetooth permissions are required for printer connectivity.';
            _isSuccess = false;
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _statusMessage = 'Failed to enable Bluetooth. Please enable it manually in settings.';
          _isSuccess = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error enabling Bluetooth: $e';
        _isSuccess = false;
        _isLoading = false;
      });
    }
  }

  Widget _buildStatusCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _printerService.isConnected
              ? [successColor.withOpacity(0.1), successColor.withOpacity(0.05)]
              : [highlightColor, backgroundColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _printerService.isConnected
              ? successColor.withOpacity(0.3)
              : borderColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _printerService.isConnected
                      ? successColor.withOpacity(0.15)
                      : errorColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _printerService.isConnected
                      ? Icons.print_outlined
                      : Icons.print_disabled_outlined,
                  color: _printerService.isConnected ? successColor : errorColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _printerService.isConnected
                          ? 'Printer Connected'
                          : 'No Printer Connected',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _printerService.isConnected
                          ? 'Ready to print'
                          : 'Connect a printer to start printing',
                      style: const TextStyle(
                        fontSize: 14,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_printerService.isConnected && _selectedDevice != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bluetooth_connected,
                        color: successColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Device Information',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow('Name', _selectedDevice!.name ?? 'Unknown'),
                  const SizedBox(height: 8),
                  _buildInfoRow('Address', _selectedDevice!.remoteId.str),
                  const SizedBox(height: 8),
                  _buildInfoRow('Status', 'Connected & Ready'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Text(
          ': ',
          style: TextStyle(
            fontSize: 13,
            color: textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeviceList() {
    if (_devices.isEmpty) {
      return _buildNoDevicesCard();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.devices_outlined,
                  size: 20,
                  color: textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Available Devices',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_devices.length} found',
                  style: const TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // Divider
          Container(
            height: 1,
            color: borderColor,
            margin: const EdgeInsets.symmetric(horizontal: 16),
          ),
          // Device list
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _devices.length,
            separatorBuilder: (context, index) => Container(
              height: 1,
              color: borderColor,
              margin: const EdgeInsets.only(left: 56),
            ),
            itemBuilder: (context, index) {
              final device = _devices[index];
              final isConnected = _printerService.isConnected && 
                                 _selectedDevice?.remoteId.str == device.remoteId.str;
              
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Device icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isConnected 
                            ? successColor.withOpacity(0.1)
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _isPrinterDevice(device) ? Icons.print_outlined : Icons.bluetooth_outlined,
                        size: 20,
                        color: isConnected ? successColor : textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Device info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name ?? 'Unknown Device',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: isConnected ? successColor : textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            device.remoteId.str,
                            style: const TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                          if (isConnected) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 14,
                                  color: successColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Connected',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: successColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Action buttons
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Test button
                        IconButton(
                          onPressed: _isLoading ? null : () => _testConnection(device),
                          icon: const Icon(Icons.wifi_tethering_outlined),
                          iconSize: 18,
                          color: textSecondary,
                          tooltip: 'Test Connection',
                        ),
                        const SizedBox(width: 4),
                        // Connect/Disconnect button
                        if (isConnected)
                          TextButton(
                            onPressed: _isLoading ? null : _disconnectDevice,
                            style: TextButton.styleFrom(
                              foregroundColor: errorColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: const Text(
                              'Disconnect',
                              style: TextStyle(fontSize: 13),
                            ),
                          )
                        else
                          ElevatedButton(
                            onPressed: _isLoading ? null : () => _connectToDevice(device),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading && _statusMessage.contains(device.name ?? '')
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Connect',
                                    style: TextStyle(fontSize: 13),
                                  ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNoDevicesCard() {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.bluetooth_disabled,
              size: 64,
              color: textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Bluetooth Devices Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              !_bluetoothEnabled 
                  ? 'Bluetooth is disabled. Please enable Bluetooth to continue.'
                  : 'Please ensure:\n'
                    '• Bluetooth is enabled\n'
                    '• Printer is paired with your device\n'
                    '• Printer is turned on and discoverable',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            if (!_bluetoothEnabled)
              ElevatedButton.icon(
                onPressed: _enableBluetooth,
                icon: const Icon(Icons.bluetooth),
                label: const Text('Enable Bluetooth'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: () => _loadBondedDevices(),
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _loadBondedDevices,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Printers'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_selectedDevice != null) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _clearSavedDevice,
                icon: const Icon(Icons.clear),
                label: const Text('Clear Saved Device'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: errorColor,
                  side: const BorderSide(color: errorColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_isLoading || !_printerService.isConnected) ? null : _printTestPage,
                icon: const Icon(Icons.print),
                label: const Text('Print Test Page'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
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
          'Printer Settings',
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _isLoading && _devices.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildStatusCard(),
                  ),
                  const SizedBox(height: 24),
                  _buildDeviceList(),
                  const SizedBox(height: 24),
                  _buildActionButtons(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  // Helper method to check if a device is likely a printer
  bool _isPrinterDevice(BluetoothDevice device) {
    if (device.name == null) return false;
    
    final name = device.name!.toLowerCase();
    final printerKeywords = [
      'printer', 'print', 'pos', 'receipt', 'thermal', 'epson', 'star', 'citizen',
      'bixolon', 'zebra', 'godex', 'tsc', 'argox', 'datamax', 'intermec', 'honeywell',
      'sato', 'cab', 'avery', 'dymo', 'brother', 'canon', 'hp', 'lexmark', 'samsung',
      'xerox', 'ricoh', 'konica', 'sharp', 'kyocera', 'pantum', 'oki', 'dell'
    ];
    
    return printerKeywords.any((keyword) => name.contains(keyword));
  }

  @override
  void dispose() {
    _printerService.dispose();
    super.dispose();
  }
}
