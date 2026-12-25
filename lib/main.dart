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
        if (kIsWeb) {
          const siteKey = String.fromEnvironment('RECAPTCHA_V3_SITE_KEY');
          if (siteKey.isNotEmpty) {
            await FirebaseAppCheck.instance.activate(
              webProvider: ReCaptchaV3Provider(siteKey),
            );
            debugPrint('[KaamHub] Firebase App Check activated for web.');
          } else {
            debugPrint(
              '[KaamHub] Web App Check skipped; configure RECAPTCHA_V3_SITE_KEY to enable it.',
            );
          }
        } else if (defaultTargetPlatform == TargetPlatform.android) {
          await FirebaseAppCheck.instance.activate(
            androidProvider: AndroidProvider.debug,
          );
          debugPrint('[KaamHub] Firebase App Check activated for Android.');
        }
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
