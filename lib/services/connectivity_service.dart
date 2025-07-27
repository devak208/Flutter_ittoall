import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../offline_services/offline_service_initializer.dart';
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _subscription;
  bool _isConnected = false;
  
  // Singleton pattern
  static final ConnectivityService _instance = ConnectivityService._internal();
  
  factory ConnectivityService() {
    return _instance;
  }
  
  ConnectivityService._internal();
  
  // Initialize the service and start listening for connectivity changes
  Future<void> initialize() async {
    await checkConnectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }
  
  // Check current connectivity status
  Future<bool> checkConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _updateConnectionStatus(result);
      return _isConnected;
    } catch (e) {
      print('Error checking connectivity: $e');
      _isConnected = false;
      return false;
    }
  }
  
  // Update connection status based on connectivity result
  void _updateConnectionStatus(ConnectivityResult result) {
    bool wasConnected = _isConnected;
    _isConnected = result != ConnectivityResult.none;
    print('Connectivity status updated: $_isConnected (${result.name})');
    
    // If connectivity changed from offline to online, trigger a sync
    if (!wasConnected && _isConnected) {
      print('ConnectivityService: Connection restored, triggering device data sync');
      OfflineServiceInitializer().syncDataWhenOnline();
    }
  }
  
  // Get current connection status
  bool get isConnected => _isConnected;
  
  // Dispose of resources
  void dispose() {
    _subscription?.cancel();
  }
}