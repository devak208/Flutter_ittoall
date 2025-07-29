import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/device_approval_cache_service.dart';
import '../services/order_cache_service.dart';
import '../screens/access_request_screen.dart';

class SessionExpiryDialog extends StatelessWidget {
  final String title;
  final String message;
  final bool showSyncedOrdersCount;
  final int syncedOrdersCount;

  const SessionExpiryDialog({
    Key? key,
    this.title = 'Session Expired',
    this.message = 'Your device session has expired. All pending orders have been synced successfully.',
    this.showSyncedOrdersCount = false,
    this.syncedOrdersCount = 0,
  }) : super(key: key);

  static Future<void> show(BuildContext context, {
    String? title,
    String? message,
    bool showSyncedOrdersCount = false,
    int syncedOrdersCount = 0,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap button to dismiss
      builder: (BuildContext context) {
        return SessionExpiryDialog(
          title: title ?? 'Session Expired',
          message: message ?? 'Your device session has expired. All pending orders have been synced successfully.',
          showSyncedOrdersCount: showSyncedOrdersCount,
          syncedOrdersCount: syncedOrdersCount,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Theme colors
    const Color primaryColor = Color(0xFF2D3748);
    const Color textPrimary = Color(0xFF2D3748);
    const Color textSecondary = Color(0xFF718096);
    const Color errorColor = Color(0xFFE53E3E);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon container
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: errorColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                color: errorColor,
                size: 32,
              ),
            ),
            SizedBox(height: 24),

            // Title
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),

            // Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: textSecondary,
                height: 1.4,
              ),
            ),

            // Show synced orders count if requested
            if (showSyncedOrdersCount && syncedOrdersCount > 0) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Text(
                  '✓ $syncedOrdersCount order${syncedOrdersCount > 1 ? 's' : ''} synced successfully',
                  style: TextStyle(
                    color: Colors.green[700],
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],

            SizedBox(height: 24),

            // Logout button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _handleLogout(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Continue to Registration',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Clearing session data...'),
              ],
            ),
          ),
        ),
      );

      // Clear all session data
      await AuthService.signOut();
      
      // Clear device approval cache
      await DeviceApprovalCacheService.instance.clearDeviceApproval();
      
      // Clear any remaining failed orders (keep synced ones for history)
      // Note: We don't clear all orders as they might be needed for history
      
      // Close loading dialog
      Navigator.of(context).pop();
      
      // Close session expiry dialog
      Navigator.of(context).pop();
      
      // Navigate to access request screen
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        (route) => false,
      );
    } catch (e) {
      print('Error during logout: $e');
      
      // Close loading dialog if it's open
      try {
        Navigator.of(context).pop();
      } catch (_) {}
      
      // Close session expiry dialog
      Navigator.of(context).pop();
      
      // Navigate to access request screen anyway
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => AccessRequestScreen()),
        (route) => false,
      );
    }
  }
}
