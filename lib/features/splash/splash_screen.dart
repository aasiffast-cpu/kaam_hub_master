import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Screen 01: Splash screen matching KaamHub app screens.html.
/// Deep forest green (#0E6B4E) canvas, amber wrench badge (#F2A516),
/// bilingual KaamHub title, and Get started CTA.
class SplashScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  const SplashScreen({super.key, this.authNotifier});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _scaleAnim = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _animController.forward();

    // Auto-route only if already authenticated
    _navigationTimer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      final auth = widget.authNotifier;
      if (auth != null && auth.isAuthenticated && auth.currentUser != null) {
        _navigateAuthenticated();
      }
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _navigateAuthenticated() {
    _navigationTimer?.cancel();
    if (!mounted) return;
    final auth = widget.authNotifier;
    if (auth == null || !auth.isAuthenticated || auth.currentUser == null) {
      Navigator.pushReplacementNamed(context, AppRoutes.language);
      return;
    }

    final user = auth.currentUser!;
    if (user.email != null && user.email!.isNotEmpty && !user.emailVerified) {
      Navigator.pushReplacementNamed(context, AppRoutes.verifyEmail);
      return;
    }

    switch (user.role) {
      case UserRole.customer:
        Navigator.pushReplacementNamed(context, AppRoutes.customerDashboard);
        break;
      case UserRole.worker:
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.serviceProviderDashboard,
        );
        break;
      case UserRole.admin:
        Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius:
                              BorderRadius.circular(AppConstants.radius28),
                        ),
                        child: const Icon(
                          Icons.handyman_rounded,
                          size: 44,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'KaamHub',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.0,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'کام ہب',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentLight,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(
                        width: 260,
                        child: Text(
                          'Verified local services, right at your door',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: AppColors.splashTextLight,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(
                        width: 280,
                        child: Text(
                          'تصدیق شدہ مقامی خدمات، آپ کے دروازے پر',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.splashTextLight,
                            height: 1.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppConstants.radius14),
                  child: InkWell(
                    onTap: _navigateAuthenticated,
                    borderRadius: BorderRadius.circular(AppConstants.radius14),
                    child: Center(
                      child: Text(
                        loc.getStarted,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                loc.corridorCities,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.splashSubtleLight,
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
