import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../bindings/auth_binding.dart';
import '../core/constants/app_strings.dart';
import '../core/localization/app_locale_notifier.dart';
import '../services/auth_notifier.dart';
import '../services/firebase_email_auth_service.dart';
import 'routes.dart';
import 'theme.dart';

/// Root Application Widget for KaamHub using GetX MVC architecture,
/// reactive authentication persistence, and bilingual localization.
class KaamHubApp extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final LocaleNotifier? localeNotifier;
  final String? initialRoute;

  /// Whether Firebase was successfully initialised.
  /// When true, FirebaseAuth / Firestore services are used.
  /// When false, local SharedPreferences session fallback is used safely.
  final bool firebaseReady;

  const KaamHubApp({
    super.key,
    this.authNotifier,
    this.localeNotifier,
    this.initialRoute,
    this.firebaseReady = false,
  });

  @override
  State<KaamHubApp> createState() => _KaamHubAppState();
}

class _KaamHubAppState extends State<KaamHubApp> {
  late final AuthNotifier _authNotifier;
  late final LocaleNotifier _localeNotifier;
  late final AuthBinding _authBinding;

  @override
  void initState() {
    super.initState();
    _authNotifier = widget.authNotifier ??
        AuthNotifier(authService: FirebaseEmailAuthService());
    _localeNotifier = widget.localeNotifier ?? LocaleNotifier();
    _authBinding = AuthBinding(
      authService: _authNotifier.authService,
      authNotifier: _authNotifier,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _localeNotifier,
      builder: (context, _) {
        return Directionality(
          textDirection: _localeNotifier.textDirection,
          child: GetMaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: _localeNotifier.locale,
            initialBinding: _authBinding,
            initialRoute: widget.initialRoute ?? AppRoutes.initial,
            onGenerateRoute: (settings) =>
                AppRoutes.onGenerateRoute(settings, _authNotifier),
          ),
        );
      },
    );
  }
}
