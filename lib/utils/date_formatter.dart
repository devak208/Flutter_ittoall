import 'package:intl/intl.dart';

class DateFormatter {
  // Format: "Jul 29, 2025, 09:26 AM" - This is your current format
  static final DateFormat _displayFormat = DateFormat('MMM dd, yyyy, hh:mm a');
  
  // Format: "MMM dd, yyyy" - For date only
  static final DateFormat _dateOnlyFormat = DateFormat('MMM dd, yyyy');
  
  // Format: "hh:mm a" - For time only  
  static final DateFormat _timeOnlyFormat = DateFormat('hh:mm a');
  
  /// Converts UTC datetime from database to local time and formats it
  /// Database format: "2025-07-29 03:56:53" (UTC)
  /// Display format: "Jul 29, 2025, 09:26 AM" (Local/IST)
  static String formatDateTime(DateTime utcDateTime) {
    // Convert UTC to local time (IST in your case)
    final localDateTime = utcDateTime.toLocal();
    return _displayFormat.format(localDateTime);
  }
  
  /// Formats datetime from database string
  /// Input: "2025-07-29 03:56:53" (UTC string from database)  
  /// Output: "Jul 29, 2025, 09:26 AM" (Local formatted)
  static String formatDateTimeFromString(String dateTimeString) {
    try {
      // Parse the database string as UTC
      final utcDateTime = DateTime.parse(dateTimeString + 'Z'); // Add Z to indicate UTC
      return formatDateTime(utcDateTime);
    } catch (e) {
      // Fallback - try parsing without Z
      try {
        final dateTime = DateTime.parse(dateTimeString);
        // Assume it's UTC if no timezone info
        final utcDateTime = DateTime.utc(
          dateTime.year, dateTime.month, dateTime.day,
          dateTime.hour, dateTime.minute, dateTime.second
        );
        return formatDateTime(utcDateTime);
      } catch (e2) {
        return 'Invalid date';
      }
    }
  }
  
  /// Get only date part: "Jul 29, 2025"
  static String formatDateOnly(DateTime utcDateTime) {
    final localDateTime = utcDateTime.toLocal();
    return _dateOnlyFormat.format(localDateTime);
  }
  
  /// Get only time part: "09:26 AM"
  static String formatTimeOnly(DateTime utcDateTime) {
    final localDateTime = utcDateTime.toLocal();
    return _timeOnlyFormat.format(localDateTime);
  }
  
  /// For order history screen - separate date and time
  /// Returns: {"date": "Jul 29, 2025", "time": "09:26 AM"}
  static Map<String, String> formatDateAndTime(DateTime utcDateTime) {
    final localDateTime = utcDateTime.toLocal();
    return {
      'date': _dateOnlyFormat.format(localDateTime),
      'time': _timeOnlyFormat.format(localDateTime),
    };
  }
  
  /// Parse database datetime string to DateTime object (UTC)
  static DateTime? parseDatabaseDateTime(String? dateTimeString) {
    if (dateTimeString == null || dateTimeString.isEmpty) return null;
    
    try {
      // Try parsing with Z first (explicit UTC)
      if (!dateTimeString.endsWith('Z')) {
        return DateTime.parse(dateTimeString + 'Z');
      }
      return DateTime.parse(dateTimeString);
    } catch (e) {
      // Fallback - assume UTC
      try {
        final dateTime = DateTime.parse(dateTimeString);
        return DateTime.utc(
          dateTime.year, dateTime.month, dateTime.day,
          dateTime.hour, dateTime.minute, dateTime.second
        );
      } catch (e2) {
        print('Error parsing date: $dateTimeString - $e2');
        return null;
      }
    }
  }
}
