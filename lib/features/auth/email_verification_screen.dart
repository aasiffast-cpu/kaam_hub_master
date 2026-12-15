import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Screen requiring users to verify their Email address before entering Dashboard.
class EmailVerificationScreen extends StatefulWidget {
  final AuthNotifier authNotifier;

  const EmailVerificationScreen({super.key, required this.authNotifier});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isChecking = false;
  bool _isResending = false;
  String? _message;
  String? _error;

  void _navigateToDashboard() {
    final user = widget.authNotifier.currentUser;
    if (user == null) return;
    switch (user.role) {
      case UserRole.customer:
        Navigator.pushReplacementNamed(context, AppRoutes.customerDashboard);
        break;
      case UserRole.worker:
        Navigator.pushReplacementNamed(
            context, AppRoutes.serviceProviderDashboard);
        break;
      case UserRole.admin:
        Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
        break;
    }
  }

  Future<void> _checkVerificationStatus() async {
    setState(() {
      _isChecking = true;
      _message = null;
      _error = null;
    });

    try {
      final isVerified =
          await widget.authNotifier.reloadEmailVerificationStatus();
      if (!mounted) return;

      if (isVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Email verified successfully! Welcome to KaamHub.'),
          ),
        );
        _navigateToDashboard();
      } else {
        setState(() {
          _error =
              'Email not verified yet. Please check your inbox and click the verification link.';
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() {
      _isResending = true;
      _message = null;
      _error = null;
    });

    try {
      await widget.authNotifier.sendEmailVerification();
      if (!mounted) return;
      setState(() {
        _message =
            'A new verification link has been sent to ${widget.authNotifier.currentUser?.email ?? 'your email'}.';
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authNotifier.currentUser;
    final email = user?.email ?? 'your registered email';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Email Verification Required'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
            onPressed: () async {
              await widget.authNotifier.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.welcome);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppConstants.paddingScreen,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceL),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(20),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_rounded,
                    size: 64,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceL),
                const Text(
                  'Verify Your Email Address',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                Text(
                  'We sent a verification link to:\n$email\n\nPlease verify your email to access the KaamHub Dashboard.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceL),

                if (_message != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.success.withAlpha(20),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusM),
                    ),
                    child: Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                ],

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withAlpha(20),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusM),
                    ),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                ],

                PrimaryButton(
                  text: 'I\'ve Verified My Email — Continue',
                  icon: Icons.check_circle_outline_rounded,
                  isLoading: _isChecking,
                  onPressed: _checkVerificationStatus,
                ),
                const SizedBox(height: AppConstants.spaceM),

                OutlinedButton.icon(
                  onPressed: _isResending ? null : _resendVerificationEmail,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(_isResending
                      ? 'Resending Email...'
                      : 'Resend Verification Link'),
                ),
                const SizedBox(height: AppConstants.spaceL),

                TextButton(
                  onPressed: () async {
                    await widget.authNotifier.signOut();
                    if (context.mounted) {
                      Navigator.pushReplacementNamed(
                          context, AppRoutes.welcome);
                    }
                  },
                  child: const Text('Log out and use a different account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
