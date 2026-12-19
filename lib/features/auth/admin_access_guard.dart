import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';

/// Security Guard Widget that protects Admin screens from unauthorized role access.
class AdminAccessGuard extends StatelessWidget {
  final AuthNotifier authNotifier;
  final Widget child;

  const AdminAccessGuard({
    super.key,
    required this.authNotifier,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final user = authNotifier.currentUser;

    // Check if authenticated AND assigned the Admin role
    if (user != null && user.isAdmin) {
      return child;
    }

    // Access Denied Shield View
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Security verification'),
            Expanded(
              child: Center(
                child: Padding(
                  padding: AppConstants.paddingScreen,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: const BoxDecoration(
                          color: AppColors.emergencyBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.gpp_bad_rounded,
                          size: 52,
                          color: AppColors.emergency,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Access Denied',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user == null
                            ? 'You must be signed in with an Administrator account to view this console.'
                            : 'Your account (${user.name} · ${user.role.displayName}) is not authorized for Administrator access.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 240,
                        child: KhActionButton.primary(
                          label: 'Admin Sign In',
                          onPressed: () {
                            Navigator.pushReplacementNamed(
                              context,
                              AppRoutes.adminSignIn,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 240,
                        child: KhActionButton.outlined(
                          label: 'Return to Role Selection',
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
