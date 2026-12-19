import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Email verification gate screen styled in the KaamHub design system.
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
            backgroundColor: AppColors.primary,
            content: Text('Email verified! Welcome to KaamHub.'),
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
            'Verification link sent to ${widget.authNotifier.currentUser?.email ?? 'your email'}.';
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
    final email =
        widget.authNotifier.currentUser?.email ?? 'your registered email';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: 'Verify your email',
              showBack: false,
              trailing: KhIconBoxButton(
                icon: Icons.logout_rounded,
                onTap: () async {
                  await widget.authNotifier.signOut();
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(context, AppRoutes.welcome);
                  }
                },
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_outlined,
                          size: 48,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Check your inbox',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We sent a verification link to $email. Click it, then tap Continue below.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 16),
                      KhCard(
                        color: AppColors.primaryTint,
                        borderColor: AppColors.primaryTintBorder,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _message!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      KhCard(
                        color: AppColors.emergencyBg,
                        borderColor: AppColors.emergencyBorder,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.emergencyDark,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    KhActionButton.primary(
                      label: 'I have verified, continue',
                      isLoading: _isChecking,
                      onPressed: _checkVerificationStatus,
                    ),
                    const SizedBox(height: 10),
                    KhActionButton.outlined(
                      label: _isResending ? 'Sending...' : 'Resend email',
                      onPressed: _isResending ? null : _resendVerificationEmail,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
