import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/access_request_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/product_cache_service.dart';
import 'services/bluetooth_printer_service.dart';
import 'services/connectivity_service.dart';
import 'services/api_service.dart';
import 'offline_services/offline_service_initializer.dart';
import 'services/device_approval_cache_service.dart';
void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize offline services
  await OfflineServiceInitializer().initialize();
  await ConnectivityService().initialize();
  await ApiService.initialize();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  // Initialize the printer service globally
  await initializePrinterService();
  
  runApp(MyApp());
}

// Global instance of the printer service
final BluetoothPrinterService printerService = BluetoothPrinterService();

Future<void> initializePrinterService() async {
  try {
    await printerService.initialize();
    await printerService.autoConnect();
    print('Printer service initialized and auto-connected');
  } catch (e) {
    print('Error initializing printer service: $e');
  }
}

class MyApp extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Access Request App",
      theme: ThemeData(
        textSelectionTheme: TextSelectionThemeData(
      cursorColor: primaryColor,              // Caret (blinking line)
      selectionColor: textSecondary,      // Highlighted background
      selectionHandleColor: primaryColor,     // The water drop handle
    ),
        visualDensity: VisualDensity.adaptivePlatformDensity,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          iconTheme: IconThemeData(color: Color(0xFF2D3748)),
          titleTextStyle: TextStyle(
            color: Color(0xFF2D3748),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      home: SplashScreen(),
      debugShowCheckedModeBanner: false,  
    );
  }
}

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  String _statusText = 'Initializing...';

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
    _animationController = AnimationController(
      duration: Duration(seconds: 1),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.repeat(reverse: true);
    _initializeApp();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _updateStatus(String status) {
    if (mounted) {
      setState(() {
        _statusText = status;
      });
    }
  }

  // Inside _SplashScreenState class, in the _initializeApp method
  Future<void> _initializeApp() async {
    try {
      print('=== App Initialization Started ===');
      _updateStatus('Starting up...');
      
      // Show loading for at least 1 second for better UX
      await Future.delayed(Duration(seconds: 1));
      
      // Initialize device approval cache service
      _updateStatus('Initializing device approval cache...');
      await DeviceApprovalCacheService.instance.init();
      print('Device approval cache initialized');
      
      // Initialize product cache service
      _updateStatus('Initializing product cache...');
      await ProductCacheService.instance.init();
      print('Product cache initialized');
      
      _updateStatus('Checking authentication...');
      
      // Initialize auth service first
      bool isAuthenticated = await AuthService.initialize();
      print('=== Authentication Result: $isAuthenticated ===');
      
      if (isAuthenticated) {
        print('User is authenticated, checking device approval...');
        _updateStatus('Checking device status...');
        
        // For authenticated users, use combined validation
        var validationResult = await AuthService.validateSessionAndDevice();
        
        // Check offline device status
        var offlineResult = await OfflineServiceInitializer().checkDeviceOnStartup(context);
        
        if (validationResult['valid']) {
          print('Both authentication and device approval are valid, syncing products...');          
          _updateStatus('Syncing product data...');          
          
          // Check connectivity before attempting to sync
          bool isConnected = await ConnectivityService().checkConnectivity();
          
          if (isConnected) {
            // Only sync when online
            print('Device is online, syncing data...');
            // Sync device data when online
            await OfflineServiceInitializer().syncDataWhenOnline();
            
            // Sync products if needed
            bool synced = await ProductCacheService.instance.syncProducts(context: context);
            if (synced) {
              print('Products synced successfully: ${ProductCacheService.instance.productCount} products');
              
              // Print sample of cached products
              final allProducts = ProductCacheService.instance.getAllCachedProducts();
              final sampleSize = allProducts.length > 5 ? 5 : allProducts.length;
              print('Sample of cached products:');
              for (int i = 0; i < sampleSize; i++) {
                print('Product ${i+1}: ${allProducts[i].productName} (${allProducts[i].proCode}) - \$${allProducts[i].price}');
              }
            } else {
              print('Failed to sync products, using existing cache');
            }
          } else {
            // Device is offline, use cached products
            print('Device is offline, using cached products');
            final cachedProducts = ProductCacheService.instance.getAllCachedProducts();
            print('Using ${cachedProducts.length} cached products from Hive database');
            
            // Show a notification about offline mode
            if (context != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Offline mode: Using ${cachedProducts.length} cached products',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: Colors.blue[700],
                  duration: Duration(seconds: 3),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  margin: EdgeInsets.all(16),
                ),
              );
            }
          }
          
          _updateStatus('Welcome back!');
          await Future.delayed(Duration(milliseconds: 500));
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => HomeScreen()),
            );
          }
        } else {
          print('Device not approved or session invalid: ${validationResult['reason']}');
          _updateStatus('Setup required...');
          await Future.delayed(Duration(milliseconds: 500));
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            );
          }
        }
      } else {
        print('User not authenticated, checking device approval...');
        _updateStatus('Checking device status...');
        
        // For unauthenticated users, check device approval
        var deviceResult = await AuthService.checkDeviceApproval();
        
        if (deviceResult['approved']) {
          print('Device is approved, navigating to sign in screen');
          _updateStatus('Device approved!');
          await Future.delayed(Duration(milliseconds: 500));
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => SignInScreen()),
            );
          }
        } else {
          print('Device is not approved, navigating to request screen');
          _updateStatus('Setup required...');
          await Future.delayed(Duration(milliseconds: 500));
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            );
          }
        }
      }
    } catch (e) {
      print('Error during initialization: $e');
      _updateStatus('Connection error...');
      await Future.delayed(Duration(seconds: 1));
      // On error, navigate to request screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        );
      }
    } finally {
      print('=== App Initialization Completed ===');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _animation,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.security,
                  size: 60,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(height: 32),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              strokeWidth: 3,
            ),
            SizedBox(height: 24),
            Text(
              _statusText,
              style: TextStyle(
                fontSize: 16,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}