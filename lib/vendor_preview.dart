import 'package:flutter/material.dart';

import 'screens/vendor/vendor_login_screen.dart';
import 'screens/vendor/vendor_theme.dart';

/// Personal preview entry point for the vendor screens.
///
/// IMPORTANT: this file must be directly inside the `lib` folder,
/// next to main.dart (NOT inside lib/screens/vendor).
///
/// Run with:
///   flutter run -d YOUR_DEVICE_ID -t lib/vendor_preview.dart
///
/// It lets you test the vendor screens without editing the shared main.dart.
/// Do not commit changes to main.dart for this purpose.
void main() {
  runApp(const VendorPreviewApp());
}

class VendorPreviewApp extends StatelessWidget {
  const VendorPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniFood Vendor (preview)',
      debugShowCheckedModeBanner: false,
      // Task 2 Style Guide theme (navy, rounded buttons, status colours).
      theme: buildVendorTheme(),
      home: const VendorLoginScreen(),
    );
  }
}