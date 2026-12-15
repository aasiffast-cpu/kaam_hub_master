import 'package:flutter/material.dart';

import '../../services/auth_notifier.dart';
import 'email_verification_screen.dart';

/// Guard wrapper that intercepts dashboard routes:
/// If the user's email is not verified, it forces display of [EmailVerificationScreen].
class EmailVerificationGuard extends StatelessWidget {
  final AuthNotifier authNotifier;
  final Widget child;

  const EmailVerificationGuard({
    super.key,
    required this.authNotifier,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final user = authNotifier.currentUser;

    // If user registered with email and email is NOT verified, block dashboard access
    if (user != null &&
        user.email != null &&
        user.email!.isNotEmpty &&
        !user.emailVerified) {
      return EmailVerificationScreen(authNotifier: authNotifier);
    }

    return child;
  }
}
