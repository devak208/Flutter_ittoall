import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';  
// Replace this import
// import '../services/device_approval_storage.dart';
// With this import
import '../services/device_approval_cache_service.dart';
import '../services/order_cache_service.dart';
import '../services/connectivity_service.dart';
import '../screens/access_request_screen.dart';
import '../utils/date_formatter.dart';
import '../components/session_expiry_dialog.dart';


class ApprovalExpirationTimer extends StatefulWidget {
  const ApprovalExpirationTimer({super.key});

  @override
  ApprovalExpirationTimerState createState() => ApprovalExpirationTimerState();
}

class ApprovalExpirationTimerState extends State<ApprovalExpirationTimer> {
  DateTime? _expiresAt;
  Timer? _timer;
  String _displayText = "";
  bool _isExpired = false;
  bool _isExpiringTomorrow = false;

  @override
  void initState() {
    super.initState();
    _loadExpirationData();
    // Update every 30 seconds to catch order sync updates more quickly
    _timer = Timer.periodic(Duration(seconds: 30), (_) => _updateExpirationDisplay());
  }

  Future<void> _loadExpirationData() async {
    // Replace this line
    // final data = await DeviceApprovalStorage.getDeviceApproval();
    // With this line
    final data = await DeviceApprovalCacheService.instance.getDeviceApproval();
    if (data != null && data['expiresAt'] != null) {
      setState(() {
        _expiresAt = data['expiresAt'];
        _isExpired = data['isExpired'] ?? false;
      });
      _updateExpirationDisplay();
    }
  }

  // Check if device approval is expiring tomorrow
  bool _checkIfExpiringTomorrow() {
    if (_expiresAt == null) return false;
    
    final expiresAt = _expiresAt!;
    
    // Create tomorrow date without reassigning
    var now = DateTime.now();
    var tomorrow = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    var endOfTomorrow = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 23, 59, 59, 999); // End of tomorrow
    
    // Create today date without reassigning
    var today = DateTime(now.year, now.month, now.day);
    var endOfToday = DateTime(today.year, today.month, today.day, 23, 59, 59, 999); // End of today
    
    return expiresAt.isBefore(endOfTomorrow) && expiresAt.isAfter(endOfToday);
  }
  
  // Check if device approval is expired
  bool _checkIfExpired() {
    if (_expiresAt == null) return false;
    return _expiresAt!.isBefore(DateTime.now());
  }

  void _updateExpirationDisplay() async {
    if (_expiresAt == null) {
      setState(() {
        _displayText = "No approval data";
      });
      return;
    }

    // Check expiration status
    final isExpired = _checkIfExpired();
    final isExpiringTomorrow = _checkIfExpiringTomorrow();
    
    setState(() {
      _isExpired = isExpired;
      _isExpiringTomorrow = isExpiringTomorrow;
    });

    if (isExpired) {
      // CRITICAL: Before logging out, check for pending orders
      await _handleDeviceExpiration();
      return;
    }

    // Use DateFormatter for proper timezone conversion
    final String formattedDate = DateFormatter.formatDateTime(_expiresAt!);
    
    // Add warning if expiring tomorrow
    final String expirationWarning = isExpiringTomorrow ? " ⚠️" : "";

    setState(() {
      _displayText = formattedDate + expirationWarning;
    });
  }

  /// Handle device expiration with proper pending orders check
  Future<void> _handleDeviceExpiration() async {
    try {
      // Get pending orders count
      final pendingOrders = await OrderCacheService.instance.getPendingOrders();
      final pendingCount = pendingOrders.length;
      
      if (pendingCount > 0) {
        // Device is expired but user has pending orders
        setState(() {
          _displayText = "Expired - $pendingCount pending order${pendingCount == 1 ? '' : 's'}";
        });
        
        // Check internet connectivity
        final connectivityService = ConnectivityService();
        final isConnected = await connectivityService.checkConnectivity();
        
        if (isConnected) {
          // Internet is available, attempt to sync orders
          print('Device expired but has $pendingCount pending orders. Attempting to sync...');
          
          try {
            // Attempt to sync pending orders
            final syncSuccess = await OrderCacheService.instance.syncPendingOrders();
            
            if (syncSuccess) {
              // Check again if there are still pending orders after sync
              final remainingOrders = await OrderCacheService.instance.getPendingOrders();
              
              if (remainingOrders.isEmpty) {
                // All orders synced successfully, show session expiry dialog
                print('All orders synced successfully. Showing session expiry dialog.');
                setState(() {
                  _displayText = "All orders synced - session expired";
                });
                
                // Show session expiry dialog with sync confirmation
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    SessionExpiryDialog.show(
                      context,
                      title: 'Session Expired',
                      message: 'Your device session has expired. All pending orders have been synced successfully.',
                      showSyncedOrdersCount: true,
                      syncedOrdersCount: pendingCount,
                    );
                  }
                });
              } else {
                // Some orders still pending, keep user logged in
                print('${remainingOrders.length} orders still pending after sync attempt.');
                setState(() {
                  _displayText = "Expired - ${remainingOrders.length} order${remainingOrders.length == 1 ? '' : 's'} pending sync";
                });
              }
            } else {
              // Sync failed, keep user logged in
              print('Order sync failed. Keeping user logged in.');
              setState(() {
                _displayText = "Expired - $pendingCount order${pendingCount == 1 ? '' : 's'} need sync";
              });
            }
          } catch (e) {
            print('Error during order sync: $e');
            setState(() {
              _displayText = "Expired - Sync failed, $pendingCount order${pendingCount == 1 ? '' : 's'} pending";
            });
          }
        } else {
          // No internet, keep user logged in with pending orders
          print('Device expired but no internet. Keeping user logged in with $pendingCount pending orders.');
          setState(() {
            _displayText = "Expired - No internet, $pendingCount order${pendingCount == 1 ? '' : 's'} pending";
          });
        }
      } else {
        // No pending orders, safe to logout
        print('Device expired and no pending orders. Logging out user.');
        setState(() {
          _displayText = "Approval expired";
        });
        await _performLogoutAndRedirect();
      }
    } catch (e) {
      print('Error handling device expiration: $e');
      // On error, show expired status but don't logout to be safe
      setState(() {
        _displayText = "Expired - Check failed";
      });
    }
  }
  
  /// Perform logout and redirect to access request screen
  Future<void> _performLogoutAndRedirect() async {
    try {
      // Clear user session and data
      // Note: We don't clear device approval data as it might be needed later
      print('Performing logout due to device expiration...');
      
      // Navigate to access request screen
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => AccessRequestScreen()),
            (route) => false,
          );
        }
      });
    } catch (e) {
      print('Error during logout and redirect: $e');
    }
  }
  
  /// Legacy method - keeping for compatibility but redirecting to new handler
  Future<void> _handleExpiredApproval() async {
    await _handleDeviceExpiration();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Match home screen theme colors
    const Color primaryColor = Color(0xFF2D3748);
    const Color textSecondary = Color(0xFF718096);
    const Color backgroundColor = Color(0xFFF7FAFC);
    const Color borderColor = Color(0xFFE2E8F0);
    const Color errorColor = Color(0xFFE53E3E);
    const Color cardColor = Colors.white;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _isExpired ? errorColor.withOpacity(0.1) : 
               _isExpiringTomorrow ? Colors.orange.withOpacity(0.1) : 
               backgroundColor,
        border: Border.all(
          color: _isExpired ? errorColor : 
                 _isExpiringTomorrow ? Colors.orange : 
                 borderColor,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isExpired ? Icons.error_outline : 
            _isExpiringTomorrow ? Icons.warning_amber_outlined :
            Icons.access_time_outlined,
            size: 16,
            color: _isExpired ? errorColor : 
                   _isExpiringTomorrow ? Colors.orange : 
                   textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            _displayText,
            style: TextStyle(
              color: _isExpired ? errorColor : 
                     _isExpiringTomorrow ? Colors.orange : 
                     primaryColor,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}