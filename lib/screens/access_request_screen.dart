import 'package:flutter/material.dart';
import '../components/email_input_field.dart';
import '../components/request_button.dart';
import '../components/status_message.dart';
import '../services/api_service.dart';
import '../models/api_models.dart';
import '../utils/device_utils.dart';

class AccessRequestScreen extends StatefulWidget {
  @override
  _AccessRequestScreenState createState() => _AccessRequestScreenState();
}

class _AccessRequestScreenState extends State<AccessRequestScreen> {
  final TextEditingController _emailController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _statusMessage = '';
  bool _isSuccess = false;
  String _deviceId = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    try {
      String deviceId = await DeviceUtils.getDeviceId();
      setState(() {
        _deviceId = deviceId;
      });
    } catch (e) {
      setState(() {
        _deviceId = 'Error loading device ID';
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleRequestAccess() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = '';
    });

    try {
      print('Starting device registration...');
      print('Email: ${_emailController.text.trim()}');
      print('Device ID: $_deviceId');
      
      DeviceRegistrationResponse response = await ApiService.registerDevice(
        _emailController.text.trim(),
      );

      setState(() {
        _isLoading = false;
        _statusMessage = response.message;
        _isSuccess = response.success;
      });

      if (response.success) {
        print('Registration successful!');
        // Show success message for longer
        await Future.delayed(Duration(seconds: 3));
        setState(() {
          _statusMessage = '';
        });
      } else {
        print('Registration failed: ${response.message}');
      }
    } catch (e) {
      print('Error during registration: $e');
      setState(() {
        _isLoading = false;
        _statusMessage = 'An error occurred. Please try again.';
        _isSuccess = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: Navigator.canPop(context) ? IconButton(
            icon: Icon(Icons.arrow_back, color: Color(0xFF2D3748)),
            onPressed: () => Navigator.pop(context),
          ) : null,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              children: [
                SizedBox(height: 40),
                
                // App logo/icon
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Color(0xFF2D3748),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFF2D3748).withOpacity(0.2),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.security,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                ),
                
                SizedBox(height: 32),
                
                // Title
                Text(
                  'Device Registration',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                  textAlign: TextAlign.center,
                ),
                
                SizedBox(height: 12),
                
                Text(
                  'Please enter your email to request access',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF718096),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                SizedBox(height: 32),
                
                // Status message if present
                if (_statusMessage.isNotEmpty)
                  Container(
                    margin: EdgeInsets.only(bottom: 24),
                    padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _isSuccess ? Color(0xFFE6F6EC) : Color(0xFFFEEAEA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _isSuccess ? Color(0xFFD1FAE5) : Color(0xFFFEE2E2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isSuccess ? Icons.check : Icons.error_outline,
                            color: _isSuccess ? Color(0xFF059669) : Color(0xFFDC2626),
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            _statusMessage,
                            style: TextStyle(
                              color: _isSuccess ? Color(0xFF059669) : Color(0xFFDC2626),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                // Device ID display
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFFF7FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Device ID',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A5568),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _deviceId,
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF718096),
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: 24),
                
                // Email input
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email Address',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D3748),
                      ),
                    ),
                    SizedBox(height: 8),
                    EmailInputField(
                      controller: _emailController,
                    ),
                  ],
                ),
                
                SizedBox(height: 32),
                
                // Request button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRequestAccess,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF2D3748),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Color(0xFF2D3748).withOpacity(0.6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Request Access',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
