import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/routes.dart';
import 'firebase_options.dart';
import 'services/auth_notifier.dart';
import 'services/firebase_email_auth_service.dart';
import 'services/firebase_notification_service.dart';

/// KaamHub app entry point.
/// Initializes Firebase when configured (via firebase_options.dart or google-services.json)
/// and restores any persisted user session from local storage.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  try {
    if (DefaultFirebaseOptions.isConfigured) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
    } else if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      // Allows Android Studio google-services.json / iOS GoogleService-Info.plist auto-init
      await Firebase.initializeApp();
      firebaseReady = true;
    }
    if (firebaseReady) {
      debugPrint('[KaamHub] Firebase initialized successfully.');
      try {
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.debug,
          webProvider: ReCaptchaV3Provider(
            'AYSUW7TtMQejyM6d4xCqLMMgMY3AtM17W390udeFzpLFa_d7rXvdizZR5MFHHuVCFiyl8EGEHlWUwK19BY7VJVsaTwniZizTepbZfwIV22gS4-1A1Roaw_Wsik5_R3NL0qYk5kG8qAL2t3a0fy7Sjhbgxw',
          ),
        );
        debugPrint('[KaamHub] Firebase App Check activated.');
      } catch (e) {
        debugPrint('[KaamHub] App Check note: $e');
      }
      await FirebaseNotificationService().initialize();
    } else {
      debugPrint(
        '[KaamHub] Firebase credentials not yet attached — running with local session storage.',
      );
    }
  } catch (e) {
    debugPrint('[KaamHub] Firebase init skipped — running in local mode: $e');
  }

  final authService = FirebaseEmailAuthService();
  final authNotifier = AuthNotifier(authService: authService);
  await authNotifier.restorePersistedSession();

  runApp(
    KaamHubApp(
      authNotifier: authNotifier,
      initialRoute: AppRoutes.splash,
      firebaseReady: firebaseReady,
    ),
  );
}
