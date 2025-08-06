# Access Request Flutter App

A simple Flutter application that demonstrates a clean project structure for collecting user email and device information.

## Project Structure

```
lib/
├── main.dart                          # App entry point
├── screens/                           # Screen widgets
│   └── access_request_screen.dart     # Main access request screen
├── components/                        # Reusable UI components
│   ├── email_input_field.dart         # Email input widget
│   ├── request_button.dart            # Request button widget
│   └── status_message.dart            # Status message widget
└── utils/                             # Utility functions
    └── device_utils.dart              # Device information utilities
```

## Features

- Clean separation of concerns with components, screens, and utilities
- Email validation
- Device ID extraction (Android ID / iOS Identifier)
- Console logging of request details
- User-friendly UI with status messages

## How it works

1. User enters their email address
2. App validates the email format
3. On button click, the app:
   - Gets the device ID and information
   - Prints details to console
   - Displays information on screen
   - Clears the email field

## Dependencies

- `device_info_plus`: For getting device information
- `email_validator`: For email validation
- `flutter`: Core Flutter framework

## Running the App

1. Ensure Flutter is installed
2. Run `flutter pub get` to install dependencies
3. Run `flutter run` to start the app

## Console Output

When you click "Request Access", you'll see output like this in the console:

```
=== ACCESS REQUEST INFO ===
Email: user@example.com
Device ID: [device_specific_id]
Platform: Android
Model: [device_model]
Brand: [device_brand]
Version: [android_version]
Timestamp: 2025-06-25T10:30:00.000Z
==========================
```

## File Descriptions

### `main.dart`
- Entry point of the application
- Sets up the MaterialApp with theme
- Routes to AccessRequestScreen

### `screens/access_request_screen.dart`
- Main screen containing the form
- Handles user interactions
- Manages state (loading, messages)
- Orchestrates the request flow

### `components/email_input_field.dart`
- Reusable email input widget
- Built-in validation
- Consistent styling

### `components/request_button.dart`
- Reusable button component
- Loading state support
- Consistent styling

### `components/status_message.dart`
- Displays status messages
- Success/error styling
- Conditional rendering

### `utils/device_utils.dart`
- Utility functions for device information
- Cross-platform device ID extraction
- Error handling for device info access
"# Flutter_ittoall" 
