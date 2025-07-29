import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_models.dart';
import '../models/api_models.dart';
import '../utils/device_utils.dart';
import 'api_service.dart';
import 'connectivity_service.dart';
import 'order_cache_service.dart';

class AuthService {
  static const String baseUrl = 'http://192.168.101.56:5000/api'; // Updated to use localhost
  static const String _sessionKey = 'session_data';
  static const String _userKey = 'user_data';

  static Session? _currentSession;
  static User? _currentUser;

  // Getter for the current session token
  static String? get token => _currentSession?.token;

  // Get current user
  static User? get currentUser => _currentUser;

  // Get current session
  static Session? get currentSession => _currentSession;

  // Checks if the user is authenticated and the session is not expired.
  static bool isAuthenticated() {
    if (_currentSession == null || _currentUser == null) {
      return false;
    }
    return !_currentSession!.isExpired;
  }

  // Initialize the service: load session from storage and validate it.
  static Future<bool> initialize() async {
    print('=== AuthService Initialization Started ===');
    
    try {
      await _loadSessionFromStorage();
      await _loadUserFromStorage();
      
      print('Session loaded: ${_currentSession != null}');
      print('User loaded: ${_currentUser != null}');
      
      if (_currentSession == null || _currentUser == null) {
        print('No session or user found in storage');
        return false;
      }
      
      print('Checking if session is expired...');
      if (_currentSession!.isExpired) {
        print('Session expired at: ${_currentSession!.expiresAt}');
        print('Current time: ${DateTime.now()}');
        await _clearSession();
        return false;
      }
      
      print('Session is valid, expires at: ${_currentSession!.expiresAt}');
      print('Current time: ${DateTime.now()}');
      
      // For now, skip server validation to prevent network issues from blocking login
      // The user can still use the app offline with cached data
      print('Skipping server validation during initialization - validation will happen on HomeScreen');
      return true;
      
      /* Uncomment this if you want server validation (might cause issues with network)
      print('Validating session with server...');
      bool isValid = await _validateTokenWithServer();
      if (!isValid) {
        print('Server validation failed, clearing session');
        await _clearSession();
        return false;
      }
      
      print('Server validation successful');
      return true;
      */
    } catch (e) {
      print('Error during initialization: $e');
      await _clearSession();
      return false;
    } finally {
      print('=== AuthService Initialization Completed ===');
    }
  }

  // Sign Up
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/v1/auth/register'), // Updated endpoint
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password, 'name': name}),
      );

      print('Sign up response status: ${response.statusCode}');
      print('Sign up response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        print('Parsed sign up response data: $responseData');
        
        // Check if we have token and user data
        if (responseData['token'] != null && responseData['user'] != null) {
          // Create session object from token
          final session = Session(
            id: 'session_${DateTime.now().millisecondsSinceEpoch}',
            userId: responseData['user']['id'].toString(), // Convert int to String
            token: responseData['token'],
            expiresAt: DateTime.now().add(Duration(days: 30)), // Default 30 days
          );
          
          final user = User.fromJson(responseData['user']);
          
          _currentSession = session;
          _currentUser = user;
          
          print('Setting current session and user from sign up');
          print('Session token: ${_currentSession!.token}');
          print('User email: ${_currentUser!.email}');
          print('Session ID: ${_currentSession!.id}');
          print('Token length: ${_currentSession!.token.length}');
          
          await _saveSessionToStorage();
          await _saveUserToStorage();
          print('Sign up session and user saved to storage');
          
          return AuthResponse(
            success: true,
            user: user,
            session: session,
          );
        } else {
          print('Sign up failed - missing token or user data');
          print('Response data: $responseData');
          return AuthResponse(
            success: false,
            error: 'Invalid response format from server',
          );
        }
      } else {
        // Handle error responses
        try {
          final responseData = json.decode(response.body);
          print('Sign up failed with status: ${response.statusCode}');
          print('Error response: $responseData');
          
          return AuthResponse(
            success: false,
            error: responseData['message'] ?? 'Registration failed',
            code: responseData['code'], // Add error code if available
          );
        } catch (e) {
          print('Failed to parse error response: $e');
          return AuthResponse(
            success: false,
            error: 'Registration failed with status: ${response.statusCode}',
          );
        }
      }
    } catch (e) {
      print('Sign up error: $e');
      return AuthResponse(
        success: false,
        error: 'Network error: Could not connect to server',
      );
    }
  }

  // Sign In
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('Attempting sign in for: $email');
      
      final response = await http.post(
        Uri.parse('$baseUrl/v1/auth/login'), // Updated endpoint
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      print('Sign in response status: ${response.statusCode}');
      print('Sign in response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('Parsed response data: $responseData');
        
        // Check if we have token and user data
        if (responseData['token'] != null && responseData['user'] != null) {
          // Create session object from token
          // In the signUp method, update the Session creation (around line 115):
          final session = Session(
            id: 'session_${DateTime.now().millisecondsSinceEpoch}',
            userId: responseData['user']['id'].toString(), // Convert int to String
            token: responseData['token'],
            expiresAt: DateTime.now().add(Duration(days: 30)), // Default 30 days
          );
          
          final user = User.fromJson(responseData['user']);
          
          _currentSession = session;
          _currentUser = user;
          
          print('Setting current session and user');
          print('Session token: ${_currentSession!.token}');
          print('User email: ${_currentUser!.email}');
          
          await _saveSessionToStorage();
          await _saveUserToStorage();
          print('Session and user saved to storage');
          
          return AuthResponse(
            success: true,
            user: user,
            session: session,
          );
        } else {
          print('Sign in failed - missing token or user data');
          return AuthResponse(
            success: false,
            error: 'Invalid response format from server',
          );
        }
      } else {
        // Handle error responses
        final responseData = json.decode(response.body);
        print('Sign in failed with status: ${response.statusCode}');
        print('Error response: $responseData');
        
        return AuthResponse(
          success: false,
          error: responseData['message'] ?? 'Login failed',
        );
      }
    } catch (e) {
      print('Sign in error: $e');
      return AuthResponse(
        success: false,
        error: 'Network error: Could not connect to server',
      );
    }
  }

  // Sign Out
  static Future<void> signOut() async {
    if (token != null) {
      try {
        await http.post(
          Uri.parse('$baseUrl/v1/auth/logout'), // Updated endpoint
          headers: {'Authorization': token!},
        );
      } catch (e) {
        print('Error during server sign-out: $e');
      }
    }
    await _clearSession();
  }

  // Forgot Password
  static Future<bool> forgotPassword({required String email}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/v1/auth/forgot-password'), // Updated endpoint
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': email,
        }),
      );
      // Assuming 200 OK for success
      return response.statusCode == 200;
    } catch (e) {
      print('Error during forgot password: $e');
      return false;
    }
  }

  // Get Current User Profile
  static Future<User?> getCurrentUser() async {
    // Return stored user if available
    if (_currentUser != null) {
      return _currentUser;
    }
    
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/v1/auth/me'),
        headers: {
          'Authorization': token!,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] != null) {
          _currentUser = User.fromJson(responseData['data']['user']);
          await _saveUserToStorage();
          return _currentUser;
        }
      } else if (response.statusCode == 401) {
        // Token is invalid, clear session
        await _clearSession();
      }
      return null;
    } catch (e) {
      print('Error getting current user: $e');
      return _currentUser; // Return stored user even if server call fails
    }
  }

  // --- Private Helper Methods ---

  // Helper method to sync pending orders before device validation
  static Future<void> _syncPendingOrdersBeforeValidation() async {
    try {
      print('AuthService: Checking for pending orders before validation...');
      
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      if (pendingOrders.isEmpty) {
        print('AuthService: No pending orders found.');
        return;
      }
      
      print('AuthService: Found ${pendingOrders.length} pending orders. Attempting to sync with current token.');
      
      // Check if we're online and have a valid token
      bool isConnected = ConnectivityService().isConnected;
      if (!isConnected) {
        print('AuthService: Device is offline, cannot sync pending orders.');
        return;
      }
      
      if (token == null) {
        print('AuthService: No authentication token available for syncing orders.');
        return;
      }
      
      print('AuthService: Attempting to sync ${pendingOrders.length} pending orders with token: ${token!.substring(0, 20)}...');
      
      // Attempt to sync pending orders
      bool syncSuccess = await OrderCacheService.instance.syncPendingOrders();
      
      if (syncSuccess) {
        final remainingOrders = await OrderCacheService.instance.getPendingOrders();
        if (remainingOrders.isEmpty) {
          print('AuthService: All pending orders successfully synced with server.');
        } else {
          print('AuthService: Partially synced orders. ${remainingOrders.length} orders still pending.');
        }
      } else {
        print('AuthService: Failed to sync pending orders with server.');
      }
    } catch (e) {
      print('AuthService: Error syncing pending orders before validation: $e');
    }
  }

  // Save session to SharedPreferences
  static Future<void> _saveSessionToStorage() async {
    if (_currentSession == null) {
      print('No session to save');
      return;
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, json.encode(_currentSession!.toJson()));
      print('Session saved to storage successfully');
      print('Session expires at: ${_currentSession!.expiresAt}');
    } catch (e) {
      print('Error saving session to storage: $e');
    }
  }

  // Load session from SharedPreferences
  static Future<void> _loadSessionFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionJson = prefs.getString(_sessionKey);
      
      if (sessionJson != null) {
        print('Found session in storage, loading...');
        _currentSession = Session.fromJson(json.decode(sessionJson));
        print('Session loaded - expires at: ${_currentSession!.expiresAt}');
        print('Current time: ${DateTime.now()}');
        print('Session expired: ${_currentSession!.isExpired}');
      } else {
        print('No session found in storage');
      }
    } catch (e) {
      print('Error loading session from storage: $e');
      _currentSession = null;
    }
  }

  // Save user to SharedPreferences
  static Future<void> _saveUserToStorage() async {
    if (_currentUser == null) {
      print('No user to save');
      return;
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, json.encode(_currentUser!.toJson()));
      print('User saved to storage successfully');
    } catch (e) {
      print('Error saving user to storage: $e');
    }
  }

  // Load user from SharedPreferences
  static Future<void> _loadUserFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_userKey);
      
      if (userJson != null) {
        print('Found user in storage, loading...');
        _currentUser = User.fromJson(json.decode(userJson));
        print('User loaded: ${_currentUser!.email}');
      } else {
        print('No user found in storage');
      }
    } catch (e) {
      print('Error loading user from storage: $e');
      _currentUser = null;
    }
  }

  // Clear session from memory and storage
  static Future<void> _clearSession() async {
    _currentSession = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    await prefs.remove(_userKey);
    print('Session and user data cleared');
  }
  
  // Clear all user data including cached orders and products
  static Future<void> clearAllUserData() async {
    try {
      print('AuthService: Clearing all user data...');
      
      // Clear session and user data
      await _clearSession();
      
      // Clear order cache
      try {
        await OrderCacheService.instance.close();
        print('AuthService: Order cache cleared');
      } catch (e) {
        print('AuthService: Error clearing order cache: $e');
      }
      
      // Clear shared preferences completely
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      print('AuthService: All user data cleared successfully');
    } catch (e) {
      print('AuthService: Error clearing all user data: $e');
    }
  }

  // Check token validity specifically for home page
  static Future<Map<String, dynamic>> validateTokenForHome() async {
    try {
      if (token == null) {
        print('No token available for validation');
        return {
          'valid': false,
          'reason': 'no_token',
          'message': 'No authentication token found'
        };
      }
      
      print('Validating token with server...');
      print('Token being sent: ${token!}');
      
      final response = await http.get(
        Uri.parse('$baseUrl/v1/auth/me'),
        headers: {
          'Authorization': token!, // Direct token without Bearer prefix (as per server expectation)
          'Content-Type': 'application/json',
        },
      );

      print('Token validation response: ${response.statusCode}');
      print('Token validation response body: ${response.body}');

      print('Token validation response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] != null) {
          // Update user data from server response
          _currentUser = User.fromJson(responseData['data']['user']);
          await _saveUserToStorage();
          print('Token validation successful');
          return {
            'valid': true,
            'user': _currentUser,
          };
        }
      } else if (response.statusCode == 401) {
        await _clearSession(); // Clear invalid session
        return {
          'valid': false,
          'reason': 'expired',
          'message': 'Your session has expired, please login again'
        };
      }
      
      // Any other failure
      print('Token validation failed with status: ${response.statusCode}');
      await _clearSession(); // Clear invalid session
      return {
        'valid': false,
        'reason': 'invalid',
        'message': 'Invalid authentication token'
      };
    } catch (e) {
      // For security, treat network errors as authentication failures
      print('Error validating token: $e');
      return {
        'valid': false,
        'reason': 'network_error',
        'message': 'Could not validate your session due to network issues'
      };
    }
  }

  // Check device approval - utility method
  // Add this to your existing AuthService class
  
  // Check device approval with offline support and pending orders consideration
  static Future<Map<String, dynamic>> checkDeviceApproval() async {
    try {
      String deviceId = await DeviceUtils.getDeviceId();
      print('AuthService: Checking device approval for device: $deviceId');
      
      // CRITICAL: Check for pending orders first and sync them before device approval check
      try {
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        if (pendingOrders.isNotEmpty) {
          print('AuthService: Found ${pendingOrders.length} pending orders. Attempting to sync before device approval check.');
          
          // Check if we're online to sync orders
          bool isConnected = ConnectivityService().isConnected;
          if (isConnected) {
            print('AuthService: Online - attempting to sync ${pendingOrders.length} pending orders');
            
            // Attempt to sync pending orders
            bool syncSuccess = await OrderCacheService.instance.syncPendingOrders();
            
            if (syncSuccess) {
              print('AuthService: Successfully synced pending orders. Now checking device approval.');
              // After successful sync, check for any remaining pending orders
              final remainingOrders = await OrderCacheService.instance.getPendingOrders();
              if (remainingOrders.isNotEmpty) {
                print('AuthService: Still have ${remainingOrders.length} pending orders after sync. Allowing temporary access.');
                return {
                  'approved': true,
                  'deviceId': deviceId,
                  'reason': 'pending_orders_partial_sync',
                  'pendingOrdersCount': remainingOrders.length,
                  'temporaryAccess': true,
                  'offline': false,
                };
              }
              // All orders synced successfully, now proceed to device approval check
              print('AuthService: All orders synced successfully. Proceeding with device approval check.');
            } else {
              print('AuthService: Failed to sync pending orders. Allowing temporary access to prevent data loss.');
              return {
                'approved': true,
                'deviceId': deviceId,
                'reason': 'pending_orders_sync_failed',
                'pendingOrdersCount': pendingOrders.length,
                'temporaryAccess': true,
                'offline': false,
              };
            }
          } else {
            print('AuthService: Offline - cannot sync ${pendingOrders.length} pending orders. Allowing temporary access.');
            return {
              'approved': true, // Temporarily approve to prevent data loss
              'deviceId': deviceId,
              'reason': 'pending_orders_offline',
              'pendingOrdersCount': pendingOrders.length,
              'temporaryAccess': true,
              'offline': true,
            };
          }
        }
        
        // No pending orders found, proceed directly with device approval check
        print('AuthService: No pending orders found. Proceeding directly with device approval check.');
      } catch (orderCheckError) {
        print('AuthService: Error checking/syncing pending orders: $orderCheckError');
        // Continue with device approval check even if order check fails
      }
      
      DeviceApprovalResponse response = await ApiService.checkDeviceApproval(deviceId);
      
      if (response.success && response.isApproved) {
        print('AuthService: Device is approved');
        return {
          'approved': true,
          'deviceId': deviceId,
          'offline': !ConnectivityService().isConnected,
        };
      } else {
        // Check for pending orders before rejecting device approval
        try {
          final pendingOrders = await OrderCacheService.instance.getPendingOrders();
          if (pendingOrders.isNotEmpty) {
            print('AuthService: Device not approved but has ${pendingOrders.length} pending orders. Allowing temporary access.');
            return {
              'approved': true, // Temporarily approve to allow order sync
              'deviceId': deviceId,
              'reason': 'pending_orders_override',
              'pendingOrdersCount': pendingOrders.length,
              'temporaryAccess': true,
              'offline': !ConnectivityService().isConnected,
            };
          } else {
            print('AuthService: Device is not approved or disabled');
          }
        } catch (orderCheckError) {
          print('AuthService: Error checking pending orders: $orderCheckError');
          print('AuthService: Device is not approved or disabled (with pending orders check error)');
        }
        
        return {
          'approved': false,
          'deviceId': deviceId,
          'reason': response.success ? 'not_approved' : 'api_error',
          'offline': !ConnectivityService().isConnected,
        };
      }
    } catch (e) {
      print('AuthService: Error checking device approval: $e');
      
        // On network error, check for pending orders and allow temporary access if needed
      try {
        final pendingOrders = await OrderCacheService.instance.getPendingOrders();
        if (pendingOrders.isNotEmpty) {
          print('AuthService: Network error but has ${pendingOrders.length} pending orders. Allowing temporary access.');
          return {
            'approved': true, // Temporarily approve to prevent data loss
            'reason': 'network_error_with_pending_orders',
            'pendingOrdersCount': pendingOrders.length,
            'temporaryAccess': true,
            'error': e.toString(),
            'offline': !ConnectivityService().isConnected,
          };
        } else {
          print('AuthService: Network error and no pending orders');
        }
      } catch (orderCheckError) {
        print('AuthService: Error checking pending orders during network error: $orderCheckError');
      }
      
      return {
        'approved': false,
        'reason': 'network_error',
        'error': e.toString(),
        'offline': !ConnectivityService().isConnected,
      };
    }
  }

  // Combined validation: check both device approval and token validity
  static Future<Map<String, dynamic>> validateSessionAndDevice() async {
    try {
      print('AuthService: Starting combined validation...');
      
      // CRITICAL: Before any device approval check, sync pending orders first
      await _syncPendingOrdersBeforeValidation();
      
      // Now check device approval
      var deviceResult = await checkDeviceApproval();
      
      // Check if device approval was bypassed due to pending orders
      if (deviceResult['temporaryAccess'] == true) {
        print('AuthService: Device has temporary access due to pending orders');
        // Allow to continue but mark that we need to check again later
        // After orders are synced, we'll need to do a proper device check
        return {
          'valid': true,
          'user': _currentUser,
          'reason': 'temporary_device_access',
          'message': 'Temporary access granted for order sync',
          'deviceResult': deviceResult,
          'needsDeviceRecheck': true,
        };
      }
      
      if (!deviceResult['approved']) {
        print('AuthService: Device not approved, ensuring all orders are synced before clearing session');
        
        // Final attempt to sync any remaining orders before clearing session
        await _syncPendingOrdersBeforeValidation();
        
        // Check one more time for any remaining orders
        final remainingOrders = await OrderCacheService.instance.getPendingOrders();
        if (remainingOrders.isNotEmpty) {
          print('AuthService: WARNING - Device not approved but still has ${remainingOrders.length} unsynced orders. Allowing temporary access.');
          return {
            'valid': true, // Allow temporary access to prevent data loss
            'user': _currentUser,
            'reason': 'device_not_approved_but_pending_orders',
            'message': 'Device not approved but has pending orders. Temporary access granted.',
            'deviceResult': deviceResult,
            'pendingOrdersCount': remainingOrders.length,
            'temporaryAccess': true,
            'needsDeviceRecheck': true,
          };
        }
        
        print('AuthService: All orders synced, now clearing session');
        await _clearSession();
        return {
          'valid': false,
          'reason': 'device_not_approved',
          'message': 'Device access has been revoked',
          'deviceResult': deviceResult,
        };
      }
      
      // Check if device is offline
      bool isOffline = !ConnectivityService().isConnected;
      print('AuthService: Device approved, device is ${isOffline ? "offline" : "online"}');
      
      // If device is offline, skip token validation and use cached user data
      if (isOffline) {
        print('AuthService: Device is offline, skipping token validation');
        // Use cached user data if available
        if (_currentUser != null) {
          return {
            'valid': true,
            'user': _currentUser,
            'reason': 'offline_mode',
            'message': 'Using cached data in offline mode',
            'deviceResult': deviceResult,
          };
        } else {
          // No cached user data available
          return {
            'valid': false,
            'reason': 'no_cached_user',
            'message': 'No user data available in offline mode',
            'deviceResult': deviceResult,
          };
        }
      }
      
      // If online, proceed with token validation
      print('AuthService: Device is online, checking token...');
      var tokenResult = await validateTokenForHome();
      return {
        'valid': tokenResult['valid'],
        'user': tokenResult['user'],
        'reason': tokenResult['reason'],
        'message': tokenResult['message'],
        'deviceResult': deviceResult,
      };
    } catch (e) {
      print('AuthService: Error in combined validation: $e');
      return {
        'valid': false,
        'reason': 'validation_error',
        'message': 'Could not validate session',
        'error': e.toString(),
      };
    }
  }
}
