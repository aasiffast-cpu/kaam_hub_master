import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../bindings/auth_binding.dart';
import '../core/constants/app_strings.dart';
import '../core/localization/app_locale_notifier.dart';
import '../models/notification_model.dart';
import '../services/auth_notifier.dart';
import '../services/firebase_email_auth_service.dart';
import '../services/firestore_notification_service.dart';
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
    _authNotifier =
        widget.authNotifier ??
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
          child: _RealtimeNotificationHost(
            authNotifier: _authNotifier,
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
          ),
        );
      },
    );
  }
}

class _RealtimeNotificationHost extends StatefulWidget {
  final AuthNotifier authNotifier;
  final Widget child;

  const _RealtimeNotificationHost({
    required this.authNotifier,
    required this.child,
  });

  @override
  State<_RealtimeNotificationHost> createState() =>
      _RealtimeNotificationHostState();
}

class _RealtimeNotificationHostState extends State<_RealtimeNotificationHost> {
  StreamSubscription<List<NotificationModel>>? _subscription;
  final Set<String> _knownNotificationIds = {};
  String? _userId;
  bool _isFirstSnapshot = true;

  @override
  void initState() {
    super.initState();
    widget.authNotifier.addListener(_handleAuthChange);
    _watchUserNotifications();
  }

  @override
  void dispose() {
    widget.authNotifier.removeListener(_handleAuthChange);
    _subscription?.cancel();
    super.dispose();
  }

  void _handleAuthChange() => _watchUserNotifications();

  void _watchUserNotifications() {
    if (Firebase.apps.isEmpty) return;
    final nextUserId = widget.authNotifier.currentUser?.uid;
    if (_userId == nextUserId) return;
    _userId = nextUserId;
    _isFirstSnapshot = true;
    _knownNotificationIds.clear();
    _subscription?.cancel();
    if (nextUserId == null || nextUserId.isEmpty) return;

    _subscription = FirestoreNotificationService()
        .notificationsStream(nextUserId)
        .listen(
          (notifications) {
            if (_isFirstSnapshot) {
              _knownNotificationIds.addAll(
                notifications.map((item) => item.id),
              );
              _isFirstSnapshot = false;
              return;
            }
            for (final notification in notifications) {
              if (_knownNotificationIds.add(notification.id) &&
                  !notification.isRead) {
                Get.snackbar(
                  notification.title,
                  notification.body,
                  snackPosition: SnackPosition.TOP,
                  duration: const Duration(seconds: 5),
                  margin: const EdgeInsets.all(12),
                );
              }
            }
          },
          onError: (Object error) {
            debugPrint('[KaamHub] Live notification stream failed: $error');
          },
        );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
