import 'package:flutter/material.dart';
import '../components/email_input_field.dart';
import '../components/password_input_field.dart';
import '../services/auth_service.dart';
import '../models/auth_models.dart';
import 'home_screen.dart';
import 'sign_up_screen.dart';
import 'forgot_password_screen.dart';
import 'access_request_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({Key? key}) : super(key: key);
  
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  
  // Field-specific error messages
  String _emailError = '';
  String _passwordError = '';
  String _generalError = '';

  // Theme colors - Clean and minimal
  static const Color primaryColor = Color(0xFF2D3748);
  // ignore: unused_field
  static const Color accentColor = Color(0xFF4A5568);
  static const Color backgroundColor = Color(0xFFF7FAFC);
  // ignore: unused_field
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);
  // ignore: unused_field
  static const Color borderColor = Color(0xFFE2E8F0);
  // ignore: unused_field
  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    setState(() {
      _emailError = '';
      _passwordError = '';
      _generalError = '';
    });
  }

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _clearErrors();
    setState(() => _isLoading = true);

    try {
      // Check device approval before attempting login using AuthService method
      var deviceResult = await AuthService.checkDeviceApproval();
      
      if (!deviceResult['approved']) {
        print('Device is not approved or disabled, redirecting to access request');
        // Clear any existing session since device is not approved
        await AuthService.signOut();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => AccessRequestScreen()),
          (Route<dynamic> route) => false,
        );
        return;
      }
      
      print('Device is approved, proceeding with login');
      
      AuthResponse response = await AuthService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      print('Sign in response received - success: ${response.success}');

      if (response.success) {
        print('Sign in successful, waiting for session save...');
        // Give time for session to be saved
        await Future.delayed(Duration(milliseconds: 500));
        
        print('Navigating to home screen');
        // Navigate to home screen on successful sign in - clear entire navigation stack
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
          (Route<dynamic> route) => false,
        );
        print('Navigation to home screen completed');
      } else {
        print('Sign in failed: ${response.error}');
        setState(() {
          // Handle specific error codes
          if (response.code == 'INVALID_CREDENTIALS') {
            _emailError = 'Invalid email or password';
            _passwordError = 'Invalid email or password';
          } else if (response.code == 'USER_NOT_FOUND') {
            _emailError = 'No account found with this email';
          } else if (response.code == 'INVALID_PASSWORD') {
            _passwordError = 'Incorrect password';
          } else if (response.error != null && response.error!.toLowerCase().contains('network')) {
            _generalError = 'Network error. Please check your connection.';
          } else if (response.error != null && response.error!.toLowerCase().contains('server')) {
            _generalError = 'Server error. Please try again later.';
          } else {
            _generalError = response.error ?? 'Sign in failed. Please try again.';
          }
        });
      }
    } catch (e) {
      print('Sign in error: $e');
      setState(() {
        if (e is AuthError) {
          _generalError = e.error;
        } else {
          _generalError = 'An unexpected error occurred. Please try again.';
        }
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            children: [
              // Top spacing
              SizedBox(height: 60),
              
              // App logo/icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.login,
                  size: 50,
                  color: Colors.white,
                ),
              ),
              
              SizedBox(height: 40),
              
              // Welcome text
              Text(
                'Welcome Back',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              
              SizedBox(height: 8),
              
              Text(
                'Sign in to continue',
                style: TextStyle(
                  fontSize: 16,
                  color: textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              
              SizedBox(height: 40),
              
              // Email field
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Email Address',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                  ),
                  SizedBox(height: 8),
                  EmailInputField(
                    controller: _emailController,
                    onChanged: (value) {
                      if (_emailError.isNotEmpty || _generalError.isNotEmpty) {
                        _clearErrors();
                      }
                    },
                  ),
                  if (_emailError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0, left: 4.0),
                      child: Text(
                        _emailError,
                        style: TextStyle(
                          color: errorColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              
              SizedBox(height: 24),
              
              // Password field
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Password',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                  ),
                  SizedBox(height: 8),
                  PasswordInputField(
                    controller: _passwordController,
                    onChanged: (value) {
                      if (_passwordError.isNotEmpty || _generalError.isNotEmpty) {
                        _clearErrors();
                      }
                    },
                  ),
                  if (_passwordError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0, left: 4.0),
                      child: Text(
                        _passwordError,
                        style: TextStyle(
                          color: errorColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              
              SizedBox(height: 16),
              
              // Forgot password
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ForgotPasswordScreen()),
                    );
                  },
                  child: Text(
                    'Forgot Password?',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              
              SizedBox(height: 24),
              
              // General error message
              if (_generalError.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(12),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: errorColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: errorColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    _generalError,
                    style: TextStyle(
                      color: errorColor,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              
              // Sign in button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    disabledBackgroundColor: primaryColor.withOpacity(0.6),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              
              SizedBox(height: 24),
              
              // Sign up link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SignUpScreen()),
                      );
                    },
                    child: Text(
                      'Sign Up',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
