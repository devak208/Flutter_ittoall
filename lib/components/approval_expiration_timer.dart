import 'dart:async';
import 'package:flutter/material.dart';
import '../services/device_approval_storage.dart';
import '../services/auth_service.dart';
import '../screens/access_request_screen.dart';


class ApprovalExpirationTimer extends StatefulWidget {
  const ApprovalExpirationTimer({Key? key}) : super(key: key);

  @override
  _ApprovalExpirationTimerState createState() => _ApprovalExpirationTimerState();
}

class _ApprovalExpirationTimerState extends State<ApprovalExpirationTimer> {
  DateTime? _expiresAt;
  Timer? _timer;
  String _displayText = "";
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _loadExpirationData();
    // Update every minute
    _timer = Timer.periodic(Duration(minutes: 1), (_) => _updateRemainingTime());
  }

  Future<void> _loadExpirationData() async {
    final data = await DeviceApprovalStorage.getDeviceApproval();
    if (data != null && data['expiresAt'] != null) {
      setState(() {
        _expiresAt = data['expiresAt'];
        _isExpired = data['isExpired'] ?? false;
      });
      _updateRemainingTime();
    }
  }

  void _updateRemainingTime() {
    if (_expiresAt == null) {
      setState(() {
        _displayText = "No approval data";
      });
      return;
    }

    final now = DateTime.now();
    if (now.isAfter(_expiresAt!)) {
      setState(() {
        _displayText = "Approval expired";
        _isExpired = true;
      });
      
      // If expired, log out user and clear data
      if (_isExpired) {
        _handleExpiredApproval();
      }
      return;
    }

    final remaining = _expiresAt!.difference(now);
    setState(() {
      if (remaining.inDays > 0) {
        _displayText = "Expires in ${remaining.inDays}d ${remaining.inHours % 24}h";
      } else if (remaining.inHours > 0) {
        _displayText = "Expires in ${remaining.inHours}h ${remaining.inMinutes % 60}m";
      } else {
        _displayText = "Expires in ${remaining.inMinutes}m";
      }
      _isExpired = false;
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
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _isExpired ? Colors.red.withOpacity(0.8) : Colors.blue.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        _displayText,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}