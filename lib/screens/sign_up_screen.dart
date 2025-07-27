import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/email_input_field.dart';
import '../components/password_input_field.dart';
import '../components/confirm_password_input_field.dart';
import '../components/name_input_field.dart';
import '../services/auth_service.dart';
import '../models/auth_models.dart';
import 'home_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({Key? key}) : super(key: key);
  
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  
  // Field-specific error messages
  String _nameError = '';
  String _emailError = '';
  String _passwordError = '';
  String _confirmPasswordError = '';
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    setState(() {
      _nameError = '';
      _emailError = '';
      _passwordError = '';
      _confirmPasswordError = '';
      _generalError = '';
    });
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _clearErrors();
    setState(() => _isLoading = true);

    try {
      AuthResponse response = await AuthService.signUp(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (response.success) {
        // Navigate to home screen on successful registration
        if (mounted) { // Add this check
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomeScreen()),
          );
        }
      } else {
        setState(() {
          // Handle specific error codes
          if (response.code == 'USER_ALREADY_EXISTS') {
            _emailError = 'An account with this email already exists';
          } else if (response.code == 'INVALID_EMAIL') {
            _emailError = 'Please enter a valid email address';
          } else if (response.code == 'WEAK_PASSWORD') {
            _passwordError = 'Password is too weak. Please use a stronger password';
          } else if (response.error != null && response.error!.toLowerCase().contains('network')) {
            _generalError = 'Network error. Please check your connection.';
          } else if (response.error != null && response.error!.toLowerCase().contains('server')) {
            _generalError = 'Server error. Please try again later.';
          } else {
            _generalError = response.error ?? 'Registration failed. Please try again.';
          }
        });
      }
    } catch (e) {
      setState(() {
        _generalError = 'Network error. Please check your connection and try again.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: backgroundColor,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: primaryColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Top spacing
                  SizedBox(height: 40),
                  
                  // Icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_add,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  
                  SizedBox(height: 32),
                  
                  // Title
                  Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  SizedBox(height: 8),
                  
                  Text(
                    'Sign up to get started',
                    style: TextStyle(
                      fontSize: 16,
                      color: textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  SizedBox(height: 40),
                  
                  // Name field
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Full Name',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                        ),
                      ),
                      SizedBox(height: 8),
                      NameInputField(
                        controller: _nameController,
                        onChanged: (value) {
                          if (_nameError.isNotEmpty || _generalError.isNotEmpty) {
                            _clearErrors();
                          }
                        },
                      ),
                      if (_nameError.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6.0, left: 4.0),
                          child: Text(
                            _nameError,
                            style: TextStyle(
                              color: errorColor,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  
                  SizedBox(height: 24),
                  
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
                  
                  SizedBox(height: 24),
                  
                  // Confirm Password field
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Confirm Password',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                        ),
                      ),
                      SizedBox(height: 8),                  
                      ConfirmPasswordInputField(
                        controller: _confirmPasswordController,
                        passwordController: _passwordController,
                        onChanged: (value) {
                          if (_confirmPasswordError.isNotEmpty || _generalError.isNotEmpty) {
                            _clearErrors();
                          }
                        },
                      ),
                      if (_confirmPasswordError.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6.0, left: 4.0),
                          child: Text(
                            _confirmPasswordError,
                            style: TextStyle(
                              color: errorColor,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  
                  SizedBox(height: 32),
                  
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
                  
                  // Sign up button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSignUp,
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
                              'Sign Up',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  
                  SizedBox(height: 24),
                  
                  // Already have account
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: TextStyle(
                          fontSize: 14,
                          color: textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 14,
                            color: primaryColor,
                            fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }
}
