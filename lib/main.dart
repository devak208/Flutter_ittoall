import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/access_request_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Access Request App",
      theme: ThemeData(
        primarySwatch: Colors.blue,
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

  Future<void> _initializeApp() async {
    try {
      print('=== App Initialization Started ===');
      _updateStatus('Starting up...');
      
      // Show loading for at least 1 second for better UX
      await Future.delayed(Duration(seconds: 1));
      
      _updateStatus('Checking authentication...');
      
      // Initialize auth service first
      bool isAuthenticated = await AuthService.initialize();
      print('=== Authentication Result: $isAuthenticated ===');
      
      if (isAuthenticated) {
        print('User is authenticated, checking device approval...');
        _updateStatus('Checking device status...');
        
        // For authenticated users, use combined validation
        var validationResult = await AuthService.validateSessionAndDevice();
        
        if (validationResult['valid']) {
          print('Both authentication and device approval are valid, navigating to home screen');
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
      backgroundColor: Colors.white,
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
                  color: Color(0xFFFF6B35),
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
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF6B35)),
              strokeWidth: 3,
            ),
            SizedBox(height: 24),
            Text(
              _statusText,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}