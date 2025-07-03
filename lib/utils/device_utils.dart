import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:android_id/android_id.dart';

class DeviceUtils {
  static Future<String> getDeviceId() async {
    try {
      if (Platform.isAndroid) {
        const androidIdPlugin = AndroidId();
        final String? androidId = await androidIdPlugin.getId();

        if (androidId != null && androidId.isNotEmpty && androidId != 'unknown') {
          print('Using Android ID: $androidId');
          return androidId;
        }
      }
      
      // Fallback for other platforms or if Android ID is not available
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'unknown-ios-device';
      }

      return 'unknown-device';
    } catch (e) {
      print('Error getting device ID: $e');
      return 'error-getting-device-id';
    }
  }

  static Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      String deviceId = await getDeviceId();
      
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        return {
          'deviceId': deviceId,
          'deviceName': androidInfo.model,
          'deviceType': 'android',
          'osVersion': androidInfo.version.release,
          'manufacturer': androidInfo.manufacturer,
          'brand': androidInfo.brand,
        };
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return {
          'deviceId': deviceId,
          'deviceName': iosInfo.name,
          'deviceType': 'ios',
          'osVersion': iosInfo.systemVersion,
          'manufacturer': 'Apple',
          'brand': 'Apple',
        };
      }
      
      return {
        'deviceId': deviceId,
        'deviceName': 'Unknown',
        'deviceType': 'unknown',
        'osVersion': 'unknown',
        'manufacturer': 'unknown',
        'brand': 'unknown',
      };
    } catch (e) {
      print('Error getting device info: $e');
      return {
        'deviceId': 'error-getting-device-id',
        'deviceName': 'Unknown',
        'deviceType': 'unknown',
        'osVersion': 'unknown',
        'manufacturer': 'unknown',
        'brand': 'unknown',
      };
    }
  }
}
