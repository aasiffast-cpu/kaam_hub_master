import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Email & Password / Phone OTP Login Screen styled in the KaamHub design system.
/// Preserves Firebase Email/Password auth & AuthController MVC integration.
class LoginScreen extends StatefulWidget {
  final AuthNotifier authNotifier;

  const LoginScreen({super.key, required this.authNotifier});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _usePhoneOtp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _navigateToDashboard(UserRole role) {
    switch (role) {
      case UserRole.customer:
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.customerDashboard,
          (route) => false,
        );
        break;
      case UserRole.worker:
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.serviceProviderDashboard,
          (route) => false,
        );
        break;
      case UserRole.admin:
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.adminDashboard,
          (route) => false,
        );
        break;
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_usePhoneOtp) {
      final rawPhone = _phoneController.text.trim();
      final formattedPhone = rawPhone.startsWith('0')
          ? '+92 ${rawPhone.substring(1)}'
          : (rawPhone.startsWith('+92') ? rawPhone : '+92 $rawPhone');

      await widget.authNotifier.sendOtp(
        phoneNumber: formattedPhone,
        onCodeSent: (verificationId) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.pushNamed(
            context,
            AppRoutes.otpVerification,
            arguments: {
              'verificationId': verificationId,
              'phoneNumber': formattedPhone,
              'role': UserRole.customer,
            },
          );
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = error;
          });
        },
      );
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    UserModel? user;
    String? err;

    if (Get.isRegistered<AuthController>()) {
      final ctrl = Get.find<AuthController>();
      user = await ctrl.login(email: email, password: password);
      err = ctrl.errorMessage.value;
    } else {
      try {
        user = await widget.authNotifier.loginWithEmail(
          email: email,
          password: password,
        );
      } catch (e) {
        err = e.toString().replaceFirst('Exception: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = user == null ? (err ?? 'Login failed.') : null;
    });

    if (user != null) {
      if (user.email != null && user.email!.isNotEmpty && !user.emailVerified) {
        Navigator.pushReplacementNamed(context, AppRoutes.verifyEmail);
      } else {
        _navigateToDashboard(user.role);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Sign in to KaamHub'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Log in with your email and password or switch to mobile OTP.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          KhFilterPill(
                            label: 'Email & Password',
                            selected: !_usePhoneOtp,
                            onTap: () => setState(() => _usePhoneOtp = false),
                          ),
                          const SizedBox(width: 8),
                          KhFilterPill(
                            label: 'Phone OTP',
                            selected: _usePhoneOtp,
                            onTap: () => setState(() => _usePhoneOtp = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (!_usePhoneOtp) ...[
                        KhInputBox(
                          controller: _emailController,
                          label: 'Email address',
                          hintText: 'ahmed@example.com',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || !v.contains('@')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        KhInputBox(
                          controller: _passwordController,
                          label: 'Password',
                          hintText: '••••••••',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Enter your password';
                            }
                            return null;
                          },
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.forgotPassword,
                            ),
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Container(
                              width: 96,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppConstants.radius14),
                                border: Border.all(
                                    color: AppColors.cardBorder, width: 1.5),
                              ),
                              child: const Center(
                                child: Text(
                                  'PK +92',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: KhInputBox(
                                controller: _phoneController,
                                hintText: '300 1234567',
                                keyboardType: TextInputType.phone,
                                validator: (v) {
                                  final clean = (v ?? '').replaceAll(' ', '');
                                  if (clean.length < 10) {
                                    return 'Enter a valid 10-digit number';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_errorMessage != null) ...[
                        KhCard(
                          color: AppColors.emergencyBg,
                          borderColor: AppColors.emergencyBorder,
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.emergencyDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      KhActionButton.primary(
                        label: _usePhoneOtp ? 'Send OTP' : 'Log In',
                        isLoading: _isLoading,
                        onPressed: _handleLogin,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'New to KaamHub? ',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pushReplacementNamed(
                              context,
                              AppRoutes.signUp,
                            ),
                            child: const Text(
                              'Sign Up',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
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
