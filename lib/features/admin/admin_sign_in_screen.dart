import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';

/// Screen 30: Admin Sign In screen with split green brand hero + authenticator code form.
class AdminSignInScreen extends StatefulWidget {
  final AuthNotifier authNotifier;

  const AdminSignInScreen({super.key, required this.authNotifier});

  @override
  State<AdminSignInScreen> createState() => _AdminSignInScreenState();
}

class _AdminSignInScreenState extends State<AdminSignInScreen> {
  final _emailController = TextEditingController(text: 'admin@kaamhub.pk');
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Please enter admin email and password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await widget.authNotifier.loginWithEmail(
        email: email,
        password: password,
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 780;

          final leftPanel = Container(
            color: AppColors.primary,
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 56 : 24,
              vertical: isWide ? 56 : 36,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isWide) ...[
                  const Align(
                    alignment: Alignment.topLeft,
                    child: KhBackButton(),
                  ),
                  const SizedBox(height: 18),
                ],
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.handyman_rounded,
                    size: 30,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'KaamHub Admin Console',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: const Text(
                    'Verify workers, inspect documents, resolve guarantee claims and keep every city running.',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.mintLightText,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    'ایڈمن کنسول',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentLight,
                    ),
                  ),
                ),
              ],
            ),
          );

          final rightPanel = Container(
            color: AppColors.surface,
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 32 : 24,
              vertical: isWide ? 56 : 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Sign in',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Use your admin email and the code from your authenticator app.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    KhInputBox(
                      controller: _emailController,
                      label: 'Email',
                      hintText: 'admin@kaamhub.pk',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _passwordController,
                      label: 'Password',
                      hintText: '••••••••••',
                      icon: Icons.lock_outline_rounded,
                      obscureText: true,
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _codeController,
                      label: '6-digit code (optional)',
                      hintText: 'Authenticator code (if MFA enabled)',
                      icon: Icons.verified_user_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emergency,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    KhActionButton.primary(
                      label: 'Sign in',
                      isLoading: _isLoading,
                      onPressed: _isLoading ? null : _signIn,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Access is logged. Only invited admins can sign in.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: leftPanel),
                Expanded(child: SingleChildScrollView(child: rightPanel)),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leftPanel,
                rightPanel,
              ],
            ),
          );
        },
      ),
    );
  }
}
