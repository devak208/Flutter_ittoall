import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_models.dart';
import '../utils/device_utils.dart';
import 'connectivity_service.dart';
import 'device_approval_storage.dart';
import 'device_approval_cache_service.dart';
class ApiService {
  static const String baseUrl = 'http://192.168.35.156:5000/api/v1';
  static final ConnectivityService _connectivityService = ConnectivityService();
  
  // Initialize the API service
  static Future<void> initialize() async {
    await _connectivityService.initialize();
  }
  
  // Check device approval with offline support
  // Update the checkDeviceApproval method in ApiService class
  static Future<DeviceApprovalResponse> checkDeviceApproval(String androidId, {bool forceRefresh = false}) async {
    print('Checking device approval for: $androidId');
    
    // First check if we have internet connectivity
    bool isConnected = await _connectivityService.checkConnectivity();
    
    // If we're offline, try to use stored data
    if (!isConnected) {
      print('No internet connection, using offline data');
      final storedData = await DeviceApprovalCacheService.instance.getDeviceApproval();
      
      if (storedData != null && !storedData['isExpired']) {
        print('Using valid stored approval data');
        return storedData['data'];
      } else {
        print('No valid stored approval data found');
        // Return a default response when offline with no valid data
        return DeviceApprovalResponse(
          success: false,
          androidId: androidId,
          isApproved: false,
          message: 'No internet connection and no valid offline data',
        );
      }
    }
    
    // If we're online and forceRefresh is true, skip the cache check
    if (forceRefresh) {
      print('Force refreshing device approval data from server');
    } else {
      // Check if we should use cached data even if online
      final shouldRefresh = await DeviceApprovalCacheService.instance.shouldRefreshFromServer();
      if (!shouldRefresh) {
        print('Using cached approval data (not expired yet)');
        final storedData = await DeviceApprovalCacheService.instance.getDeviceApproval();
        return storedData!['data'];
      }
    }
    
    // If we're online and need fresh data, make the API call
    try {
      print('Making API call to check device approval');
      
      final response = await http.get(
        Uri.parse('$baseUrl/$androidId/approved'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(Duration(seconds: 10)); // Add timeout to prevent hanging
      
      print('Approval check response status: ${response.statusCode}');
      print('Approval check response body: ${response.body}');
      
      if (response.statusCode == 200) {
        // Inside the try block where you parse the response
        try {
          final Map<String, dynamic> responseData = json.decode(response.body);
          
          // If the response contains data array, extract the first item
          if (responseData.containsKey('data') && responseData['data'] is List && responseData['data'].isNotEmpty) {
            final deviceData = responseData['data'][0];
            final approvalResponse = DeviceApprovalResponse(
              success: true,
              androidId: deviceData['androidId'] ?? androidId,
              isApproved: deviceData['isApproved'] ?? false,
              message: 'Device approval status retrieved',
              expiresAt: deviceData['expiresAt'] != null ? DateTime.parse(deviceData['expiresAt']) : null,
            );
            
            // If the device is approved, store the data for offline use
            if (approvalResponse.isApproved) {
              await DeviceApprovalCacheService.instance.saveDeviceApproval(approvalResponse);
            }
            
            return approvalResponse;
          } else {
            // Handle the case where the response doesn't have a data array
            final approvalResponse = DeviceApprovalResponse.fromJson(responseData);
            
            // If the device is approved, store the data for offline use
            if (approvalResponse.success && approvalResponse.isApproved) {
              await DeviceApprovalCacheService.instance.saveDeviceApproval(approvalResponse);
            }
            
            return approvalResponse;
          }
        } catch (parseError) {
          print('Error parsing approval response: $parseError');
          return DeviceApprovalResponse(
            success: false,
            androidId: androidId,
            isApproved: false,
            message: 'Error parsing server response',
          );
        }
      } else if (response.statusCode == 404) {
        // Device not found on server
        print('Device not found on server');
        
        // Clear any stored approval data
        await DeviceApprovalCacheService.instance.clearDeviceApproval();
        
        // Return a response indicating device needs registration
        return DeviceApprovalResponse(
          success: false,
          androidId: androidId,
          isApproved: false,
          message: 'Device not found. Please register this device.',
        );
      } else {
        // Other server error
        print('Server error: ${response.statusCode}');
        return DeviceApprovalResponse(
          success: false,
          androidId: androidId,
          isApproved: false,
          message: 'Server error: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Network error checking device approval: $e');
      
      // Try to use stored data if available and not expired
      final storedData = await DeviceApprovalCacheService.instance.getDeviceApproval();
      if (storedData != null && !storedData['isExpired']) {
        print('Network error, using stored data');
        return storedData['data'];
      }
      
      // No valid stored data, return error
      return DeviceApprovalResponse(
        success: false,
        androidId: androidId,
        isApproved: false,
        message: 'Network error: $e',
      );
    }
  }
  
  static Future<DeviceRegistrationResponse> registerDevice(String email) async {
    // First check if we have internet connectivity
    bool isConnected = await _connectivityService.checkConnectivity();
    
    if (!isConnected) {
      return DeviceRegistrationResponse(
        success: false,
        message: 'No internet connection. Please connect to the internet to register your device.',
        data: null,
      );
    }
    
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
