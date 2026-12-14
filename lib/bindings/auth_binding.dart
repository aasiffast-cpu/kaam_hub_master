import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../services/auth_notifier.dart';
import '../services/auth_service.dart';
import '../services/firebase_email_auth_service.dart';
import '../services/local_session_service.dart';

/// GetX Dependency Injection Binding for MVC Auth Architecture.
class AuthBinding extends Bindings {
  final AuthService? authService;
  final AuthNotifier? authNotifier;

  AuthBinding({this.authService, this.authNotifier});

  @override
  void dependencies() {
    if (!Get.isRegistered<LocalSessionService>()) {
      Get.put<LocalSessionService>(LocalSessionService(), permanent: true);
    }

    final service = authService ?? FirebaseEmailAuthService();
    final notifier = authNotifier ?? AuthNotifier(authService: service);

    if (Get.isRegistered<AuthNotifier>() &&
        identical(Get.find<AuthNotifier>(), notifier) &&
        Get.isRegistered<AuthController>()) {
      return;
    }

    if (Get.isRegistered<AuthController>()) {
      Get.delete<AuthController>(force: true);
    }
    if (Get.isRegistered<AuthNotifier>()) {
      Get.delete<AuthNotifier>(force: true);
    }
    if (Get.isRegistered<AuthService>()) {
      Get.delete<AuthService>(force: true);
    }

    Get.put<AuthService>(service, permanent: true);
    Get.put<AuthNotifier>(notifier, permanent: true);
    Get.put<AuthController>(
      AuthController(authService: service, authNotifier: notifier),
      permanent: true,
    );
  }
}
