import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';  
// Replace this import
// import '../services/device_approval_storage.dart';
// With this import
import '../services/device_approval_cache_service.dart';
import '../screens/access_request_screen.dart';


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
    // Update every minute
    _timer = Timer.periodic(Duration(minutes: 1), (_) => _updateExpirationDisplay());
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

  void _updateExpirationDisplay() {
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
      setState(() {
        _displayText = "Approval expired";
      });
      
      // If expired, log out user and clear data
      _handleExpiredApproval();
      return;
    }

    // Format the expiration date with 12-hour format and AM/PM indicator
    final DateFormat formatter = DateFormat('MMM dd, yyyy, hh:mm a');
    final String formattedDate = formatter.format(_expiresAt!);
    
    // Add warning if expiring tomorrow
    final String expirationWarning = isExpiringTomorrow ? " (Expires tomorrow)" : "";
    
    setState(() {
      _displayText = formattedDate + expirationWarning;
    });
  }

  Future<void> _handleExpiredApproval() async {
    // Only handle expiration once
    if (!_isExpired) return;
        
    // Navigate to access request screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _isExpired ? Colors.red.withAlpha(204) : 
               _isExpiringTomorrow ? Colors.orange.withAlpha(204) : 
               Colors.blue.withAlpha(204),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        _displayText,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}