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
      onTap: () => FocusScope.of(context).unfocus(), // Dismiss keyboard when tapping outside
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: false, // Don't resize automatically
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              children: [
                // Top spacing
                SizedBox(height: 40),
                
                // App logo/icon placeholder
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.security,
                    size: 60,
                    color: Colors.grey[600],
                  ),
                ),
                
                SizedBox(height: 40),
                
                // Email input section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email Address',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8),
                    EmailInputField(
                      controller: _emailController,
                      onChanged: (value) {
                        // Clear status message when user starts typing
                        if (_statusMessage.isNotEmpty) {
                          setState(() {
                            _statusMessage = '';
                          });
                        }
                      },
                    ),
                  ],
                ),
                
                SizedBox(height: 24),
                
                // Device ID display section
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Device ID',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _deviceId,
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: 'monospace',
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: 24),
                
                // Request button
                RequestButton(
                  onPressed: _isLoading ? null : _handleRequestAccess,
                  isLoading: _isLoading,
                ),
                
                SizedBox(height: 16),
                
                // Subtitle text
                Text(
                  "We'll notify you as soon as we're ready\nto approve you",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
                
                SizedBox(height: 24),
                
                // Status message
                if (_statusMessage.isNotEmpty)
                  StatusMessage(
                    message: _statusMessage,
                    isSuccess: _isSuccess,
                  ),
                
                // Add some bottom padding
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
