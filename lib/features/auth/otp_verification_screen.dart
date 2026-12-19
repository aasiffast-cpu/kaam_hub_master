import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Screen 05: 6-digit OTP verification with custom numeric keypad matching KaamHub app screens.html.
class OtpVerificationScreen extends StatefulWidget {
  final AuthNotifier authNotifier;
  final String verificationId;
  final String phoneNumber;
  final String? name;
  final UserRole initialRole;

  const OtpVerificationScreen({
    super.key,
    required this.authNotifier,
    required this.verificationId,
    required this.phoneNumber,
    this.name,
    this.initialRole = UserRole.customer,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  late String _verificationId;
  String _code = '';
  bool _isLoading = false;
  bool _isResending = false;
  String? _errorMessage;

  int _resendCountdown = 42;
  Timer? _timer;

  bool get _isDemoVerification => _verificationId.startsWith('local_verif_');

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _startCountdown();
  }

  void _startCountdown() {
    _resendCountdown = 42;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onKeyTap(String digit) {
    if (_code.length >= 6) return;
    setState(() {
      _code += digit;
      _errorMessage = null;
    });
  }

  void _onBackspace() {
    if (_code.isEmpty) return;
    setState(() {
      _code = _code.substring(0, _code.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _handleVerify() async {
    if (_code.length != 6) {
      setState(() => _errorMessage = 'Please enter all 6 digits.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await widget.authNotifier.verifyOtp(
        verificationId: _verificationId,
        smsCode: _code,
        defaultName: widget.name,
        initialRole: widget.initialRole,
      );

      if (!mounted) return;

      final role = user?.role ?? widget.initialRole;
      switch (role) {
        case UserRole.customer:
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.profileSetup,
            (r) => false,
          );
          break;
        case UserRole.worker:
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.workerDocumentUpload,
            (r) => false,
          );
          break;
        case UserRole.admin:
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.adminDashboard,
            (r) => false,
          );
          break;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll('AppException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _code.length.clamp(0, 5);
    final countdownFormatted =
        '0:${_resendCountdown.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Verify your number'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Enter the code sent to ${widget.phoneNumber}',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: List.generate(6, (i) {
                        final char = i < _code.length ? _code[i] : '';
                        final isActive = i == activeIndex && _code.length < 6;
                        return Expanded(
                          child: Container(
                            height: 60,
                            margin: EdgeInsets.only(right: i < 5 ? 8 : 0),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radius14),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                                width: isActive ? 2 : 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                char,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _resendCountdown > 0
                            ? Text(
                                'Resend code in $countdownFormatted',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : GestureDetector(
                                onTap: _isResending
                                    ? null
                                    : () async {
                                        setState(() {
                                          _isResending = true;
                                          _errorMessage = null;
                                        });
                                        await widget.authNotifier.sendOtp(
                                          phoneNumber: widget.phoneNumber,
                                          onCodeSent: (newId) {
                                            if (!mounted) return;
                                            setState(() {
                                              _verificationId = newId;
                                              _isResending = false;
                                              _code = '';
                                            });
                                            _startCountdown();
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  newId.startsWith('local_verif_')
                                                      ? 'Demo OTP ready (123456). Real SMS requires native Android or HTTPS domain.'
                                                      : 'OTP resent to ${widget.phoneNumber}.',
                                                ),
                                              ),
                                            );
                                          },
                                          onError: (err) {
                                            if (!mounted) return;
                                            setState(() {
                                              _isResending = false;
                                              _errorMessage = err;
                                            });
                                          },
                                        );
                                      },
                                child: Text(
                                  _isResending ? 'Sending...' : 'Resend code',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Text(
                            'Change number',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    KhActionButton.primary(
                      label: 'Verify and continue',
                      isLoading: _isLoading,
                      onPressed: _handleVerify,
                    ),
                    const SizedBox(height: 8),
                    if (_isDemoVerification) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.amberBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.amberBorder),
                        ),
                        child: Text(
                          'Web/local fallback active (Firebase SMS requires native Android app or HTTPS authorized domain). Use demo code 123456.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.amberText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            setState(() => _code = '123456');
                          },
                          child: const Text(
                            'Fill demo code (123456)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    // 3x4 numeric keypad matching design
                    _KeypadGrid(
                      onDigit: _onKeyTap,
                      onBackspace: _onBackspace,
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

class _KeypadGrid extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  const _KeypadGrid({required this.onDigit, required this.onBackspace});

  @override
  Widget build(BuildContext context) {
    final keys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      '', '0', 'back',
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: keys.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.1,
      ),
      itemBuilder: (context, idx) {
        final k = keys[idx];
        if (k.isEmpty) return const SizedBox.shrink();
        if (k == 'back') {
          return Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onBackspace,
              borderRadius: BorderRadius.circular(14),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          );
        }
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onDigit(k),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Center(
                child: Text(
                  k,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
