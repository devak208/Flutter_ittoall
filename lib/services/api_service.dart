import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_models.dart';
import '../utils/device_utils.dart';

class ApiService {
  static const String baseUrl = 'http://api.devdock.site/api/v1';
  
  static Future<DeviceApprovalResponse> checkDeviceApproval(String androidId) async {
    try {
      print('Checking device approval for: $androidId');
      
      final response = await http.get(
        Uri.parse('$baseUrl/$androidId/approved'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      
      print('Approval check response status: ${response.statusCode}');
      print('Approval check response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return DeviceApprovalResponse.fromJson(responseData);
      } else {
        return DeviceApprovalResponse(
          success: false,
          androidId: androidId,
          isApproved: false,
          message: 'Failed to check approval status',
        );
      }
    } catch (e) {
      print('Error checking device approval: $e');
      return DeviceApprovalResponse(
        success: false,
        androidId: androidId,
        isApproved: false,
        message: 'Network error: ${e.toString()}',
      );
    }
  }
  
  static Future<DeviceRegistrationResponse> registerDevice(String email) async {
    try {
      print('=== ApiService.registerDevice() called ===');
      print('Email: $email');
      
      // Get the actual device ID
      String androidId = await DeviceUtils.getDeviceId();
      print('Device ID: $androidId');
      
      // Prepare the request body exactly as you specified
      final Map<String, dynamic> requestBody = {
        'email': email,
        'androidId': androidId,
      };
      
      print('Sending request to: $baseUrl/register');
      print('Request body: ${json.encode(requestBody)}');
      
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(requestBody),
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        
        // Check if we have token and user data (indicates successful registration)
        if (responseData['token'] != null && responseData['user'] != null) {
          // This is a successful registration response with immediate approval
          return DeviceRegistrationResponse(
            success: true,
            message: 'Registration successful! Device has been registered and approved.',
            data: DeviceRegistrationData(
              id: responseData['user']['id'],
              email: responseData['user']['email'],
              androidId: androidId,
              status: 'approved', // Since we got token, device is approved
            ),
          );
        } else if (responseData['device'] != null) {
          // Handle the old format (if backend changes to return device data)
          return DeviceRegistrationResponse(
            success: true,
            message: responseData['message'] ?? 'Registration successful',
            data: DeviceRegistrationData.fromJson(responseData['device']),
          );
        } else if (responseData['message'] != null) {
          // Handle response with just a message (device pending approval)
          return DeviceRegistrationResponse(
            success: true,
            message: responseData['message'],
            data: null,
          );
        } else {
          // Handle other success cases
          return DeviceRegistrationResponse(
            success: true,
            message: 'Registration successful',
            data: null,
          );
        }
      } else {
        // Handle error responses
        String errorMessage = 'Registration failed';
        try {
          final Map<String, dynamic> errorData = json.decode(response.body);
          errorMessage = errorData['message'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }
        
        return DeviceRegistrationResponse(
          success: false,
          message: errorMessage,
          data: null,
        );
      }
    } catch (e) {
      print('Error during API call: $e');
      return DeviceRegistrationResponse(
        success: false,
        message: 'Network error. Please check your connection and try again.',
        data: null,
      );
    }
  }
}
