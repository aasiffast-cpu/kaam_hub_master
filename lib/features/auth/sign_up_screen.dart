import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/city_location.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Dedicated Sign-Up / Registration View (MVC/GetX) supporting Firebase Email/Password
/// registration with email verification, plus optional Phone OTP registration.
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
  final _phoneController = TextEditingController();

  UserRole _selectedRole = UserRole.customer;
  String _selectedCity = 'Sahiwal';
  String _selectedCategory = AppStrings.catPlumber;
  int _experienceYears = 3;
  bool _agreedToTerms = true;
  bool _usePhoneOtp = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool _isLoading = false;
  String? _errorMessage;

  final List<String> _serviceCategories = [
    AppStrings.catPlumber,
    AppStrings.catElectrician,
    AppStrings.catMistri,
    AppStrings.catCarWasher,
    AppStrings.catMechanic,
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _goToDashboard(UserRole role) {
    final targetRoute = role == UserRole.worker
        ? AppRoutes.serviceProviderDashboard
        : AppRoutes.customerDashboard;
    Navigator.pushNamedAndRemoveUntil(context, targetRoute, (route) => false);
  }

  Future<void> _showVerificationDialog(UserModel user) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_unread_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(child: Text('Verify Your Email')),
          ],
        ),
        content: Text(
          'Your account for ${user.name} has been created and a verification email has been sent to ${user.email ?? 'your email'}.\n\nYour profile is also saved locally for offline access.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (Get.isRegistered<AuthController>()) {
                await Get.find<AuthController>().resendVerificationEmail();
              } else {
                await widget.authNotifier.sendEmailVerification();
              }
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Verification email resent!'),
                  ),
                );
              }
            },
            child: const Text('Resend Email'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _goToDashboard(user.role);
            },
            child: const Text('Continue to Dashboard'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreedToTerms) {
      setState(() {
        _errorMessage =
            'Please accept the Terms of Service to create an account.';
      });
      return;
    }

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
              'name': _nameController.text.trim(),
              'role': _selectedRole,
              'city': _selectedCity,
              'serviceCategory': _selectedRole == UserRole.worker
                  ? _selectedCategory
                  : null,
              'experienceYears': _selectedRole == UserRole.worker
                  ? _experienceYears
                  : null,
            },
          );
        },
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = err;
          });
        },
      );
      return;
    }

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
      await _showVerificationDialog(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppConstants.paddingScreen,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppConstants.spaceS),

                const Text(
                  'Join KaamHub Marketplace',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceXS),
                const Text(
                  'Create your account to book verified home maintenance services in your city.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceM),

                // Registration Method Toggle
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _usePhoneOtp = !_usePhoneOtp;
                        _errorMessage = null;
                      });
                    },
                    child: Text(
                      _usePhoneOtp
                          ? 'Register with Email & Password'
                          : 'Register with Phone OTP instead',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // 1. Account Role Picker
                const Text(
                  'Choose Your Account Type:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_outline, size: 18),
                            SizedBox(width: 6),
                            Text('Customer'),
                          ],
                        ),
                        selected: _selectedRole == UserRole.customer,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _selectedRole == UserRole.customer
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedRole = UserRole.customer);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceM),
                    Expanded(
                      child: ChoiceChip(
                        label: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.construction_outlined, size: 18),
                            SizedBox(width: 6),
                            Text('Service Worker'),
                          ],
                        ),
                        selected: _selectedRole == UserRole.worker,
                        selectedColor: AppColors.secondary,
                        labelStyle: TextStyle(
                          color: _selectedRole == UserRole.worker
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedRole = UserRole.worker);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceL),

                // 2. Full Name
                AppTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hintText: 'e.g. Muhammad Ali',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter your full name';
                    }
                    if (val.trim().length < 2) {
                      return 'Name must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spaceM),

                if (!_usePhoneOtp) ...[
                  // 3. Email Address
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

                  // 4. Password
                  AppTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hintText: 'Minimum 6 characters',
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
                        return 'Please enter a password';
                      }
                      if (val.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceM),

                  // 5. Confirm Password
                  AppTextField(
                    controller: _confirmPasswordController,
                    label: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    obscureText: _obscureConfirmPassword,
                    prefixIcon: const Icon(Icons.lock_person_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please confirm your password';
                      }
                      if (val != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                ] else ...[
                  AppTextField(
                    controller: _phoneController,
                    label: 'Mobile Number',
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
                        return 'Please enter your phone number';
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

                // City Selector (Sahiwal to Lahore corridor)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'City / Region',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceXS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spaceM,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusM,
                        ),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCity,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          items: CorridorCities.all.map((c) {
                            return DropdownMenuItem<String>(
                              value: c.name,
                              child: Text('${c.name} (${c.district})'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedCity = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceM),

                // Worker Specific Fields
                if (_selectedRole == UserRole.worker) ...[
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceM),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withAlpha(15),
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      border: Border.all(
                        color: AppColors.secondary.withAlpha(40),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.handyman,
                              color: AppColors.secondary,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Worker Professional Details:',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceM),
                        const Text(
                          'Primary Trade / Service:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spaceM,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusM,
                            ),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCategory,
                              isExpanded: true,
                              items: _serviceCategories.map((cat) {
                                return DropdownMenuItem<String>(
                                  value: cat,
                                  child: Text(cat),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedCategory = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceM),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Experience:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '$_experienceYears Years',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _experienceYears.toDouble(),
                          min: 1,
                          max: 25,
                          divisions: 24,
                          activeColor: AppColors.secondary,
                          onChanged: (v) =>
                              setState(() => _experienceYears = v.round()),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceM),
                ],

                // Terms Checkbox
                Row(
                  children: [
                    Checkbox(
                      value: _agreedToTerms,
                      onChanged: (v) =>
                          setState(() => _agreedToTerms = v ?? true),
                      activeColor: AppColors.primary,
                    ),
                    const Expanded(
                      child: Text(
                        'I agree to KaamHub Terms of Service, Privacy Policy & Verification Standards.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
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
                  text: _usePhoneOtp
                      ? 'Register & Send OTP'
                      : 'Create Account & Verify Email',
                  isLoading: _isLoading,
                  icon: Icons.person_add_rounded,
                  onPressed: _handleSignUp,
                ),

                const SizedBox(height: AppConstants.spaceL),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.login,
                        );
                      },
                      child: const Text(
                        'Log In',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
