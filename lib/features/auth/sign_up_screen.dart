import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Registration screen styled in the KaamHub design system.
/// Preserves Firebase Email/Password registration & Phone OTP fallback.
class SignUpScreen extends StatefulWidget {
  final AuthNotifier authNotifier;

  const SignUpScreen({super.key, required this.authNotifier});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  UserRole _selectedRole = UserRole.customer;
  String _selectedCity = 'Sahiwal';
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  static const List<String> _cities = [
    'Sahiwal',
    'Lahore',
    'Okara',
    'Multan',
    'Faisalabad',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    UserModel? created;
    String? err;

    if (Get.isRegistered<AuthController>()) {
      final ctrl = Get.find<AuthController>();
      created = await ctrl.register(
        fullName: fullName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        initialRole: _selectedRole,
      );
      err = ctrl.errorMessage.value;
    } else {
      try {
        created = await widget.authNotifier.registerWithEmail(
          fullName: fullName,
          email: email,
          password: password,
          initialRole: _selectedRole,
        );
      } catch (e) {
        err = e.toString().replaceFirst('Exception: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = created == null ? (err ?? 'Registration failed.') : null;
    });

    if (created != null) {
      if (created.role == UserRole.worker) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.workerDocumentUpload,
          (r) => false,
        );
      } else {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.profileSetup,
          (r) => false,
        );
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
            const KhHeader(title: 'Create account'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Join KaamHub as a customer or service worker.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          KhFilterPill(
                            label: 'Customer',
                            selected: _selectedRole == UserRole.customer,
                            onTap: () => setState(
                                () => _selectedRole = UserRole.customer),
                          ),
                          const SizedBox(width: 8),
                          KhFilterPill(
                            label: 'Worker',
                            selected: _selectedRole == UserRole.worker,
                            onTap: () =>
                                setState(() => _selectedRole = UserRole.worker),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      KhInputBox(
                        controller: _nameController,
                        label: 'Full name',
                        hintText: 'Ahmed Khan',
                        icon: Icons.person_outline_rounded,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter your full name'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      KhInputBox(
                        controller: _emailController,
                        label: 'Email address',
                        hintText: 'ahmed@example.com',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Please enter a valid email address'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Your city',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _cities
                            .map((c) => KhFilterPill(
                                  label: c,
                                  selected: _selectedCity == c,
                                  onTap: () =>
                                      setState(() => _selectedCity = c),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      KhInputBox(
                        controller: _passwordController,
                        label: 'Password',
                        hintText: 'At least 6 characters',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Password must be at least 6 characters'
                            : null,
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
                      const SizedBox(height: 14),
                      KhInputBox(
                        controller: _confirmPasswordController,
                        label: 'Confirm password',
                        hintText: 'Re-enter password',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscureConfirm,
                        validator: (v) => v != _passwordController.text
                            ? 'Passwords do not match'
                            : null,
                        suffix: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () =>
                              setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        KhCard(
                          color: AppColors.emergencyBg,
                          borderColor: AppColors.emergencyBorder,
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.emergencyDark,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      KhActionButton.primary(
                        label: 'Create account',
                        isLoading: _isLoading,
                        onPressed: _handleSignUp,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Already registered? ',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pushReplacementNamed(
                              context,
                              AppRoutes.login,
                            ),
                            child: const Text(
                              'Sign in',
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
