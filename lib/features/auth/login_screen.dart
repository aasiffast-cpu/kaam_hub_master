import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Dedicated Login screen (MVC/GetX View) supporting Firebase Email & Password
/// authentication, session persistence, Forgot Password, and Phone OTP fallback.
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
  bool _rememberMe = true;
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

  Future<void> _quickDemoLogin(UserRole role) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await widget.authNotifier.signInWithDemo(role);
    if (!mounted) return;
    setState(() => _isLoading = false);
    _navigateToDashboard(role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account Login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppConstants.paddingScreen,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppConstants.spaceM),

                // Brand Logo & Header
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(50),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.handyman_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceM),
                const Text(
                  'Welcome Back to KaamHub',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceXS),
                const Text(
                  'Log in to manage your bookings, services, and account profile',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceXL),

                if (!_usePhoneOtp) ...[
                  AppTextField(
                    controller: _emailController,
                    label: 'Email Address',
                    hintText: 'student@university.edu.pk',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email_outlined),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'Please enter your email address';
                      }
                      if (!GetUtils.isEmail(text)) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                  AppTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hintText: '••••••••',
                    obscureText: _obscurePassword,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please enter your password';
                      }
                      if (val.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceXS),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.forgotPassword);
                      },
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  AppTextField(
                    controller: _phoneController,
                    label: 'Registered Mobile Number',
                    hintText: '0300 1234567',
                    keyboardType: TextInputType.phone,
                    prefixIcon: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      width: 70,
                      child: const Text(
                        '🇵🇰 +92',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter your mobile number';
                      }
                      final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
                      if (clean.length < 9) {
                        return 'Enter a valid 10 or 11 digit mobile number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                ],

                // Keep Signed In & Auth Mode Switch
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _rememberMe,
                          onChanged: (v) =>
                              setState(() => _rememberMe = v ?? true),
                          activeColor: AppColors.primary,
                        ),
                        const Text(
                          'Keep me logged in',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _usePhoneOtp = !_usePhoneOtp;
                          _errorMessage = null;
                        });
                      },
                      child: Text(
                        _usePhoneOtp
                            ? 'Use Email & Password'
                            : 'Use Phone OTP',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: AppConstants.spaceS),
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceM),
                    decoration: BoxDecoration(
                      color: AppColors.error.withAlpha(20),
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: AppConstants.spaceL),

                PrimaryButton(
                  text: _usePhoneOtp ? 'Send Login OTP Code' : 'Log In',
                  isLoading: _isLoading,
                  icon:
                      _usePhoneOtp ? Icons.sms_outlined : Icons.login_rounded,
                  onPressed: _handleLogin,
                ),

                const SizedBox(height: AppConstants.spaceL),

                // Sign Up Switch Prompt
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account? ",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.signUp,
                        );
                      },
                      child: const Text(
                        'Sign Up Now',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppConstants.spaceXL),
                const Divider(),
                const SizedBox(height: AppConstants.spaceM),

                const Text(
                  'Quick 1-Tap Login (Preview Accounts):',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.person, size: 16),
                      label: const Text('Customer (Ahmed)'),
                      onPressed: () => _quickDemoLogin(UserRole.customer),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.handyman, size: 16),
                      label: const Text('Worker (Rashid)'),
                      onPressed: () => _quickDemoLogin(UserRole.worker),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.shield,
                        size: 16,
                        color: AppColors.accent,
                      ),
                      label: const Text('Admin (Supervisor)'),
                      onPressed: () => _quickDemoLogin(UserRole.admin),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceL),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
