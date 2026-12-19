import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';

/// Screen 03: Choose role screen matching KaamHub app screens.html.
class RoleSelectionScreen extends StatelessWidget {
  final AuthNotifier? authNotifier;

  const RoleSelectionScreen({super.key, this.authNotifier});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final currentUser = authNotifier?.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: loc.howWillYouUse,
              onBack: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, AppRoutes.language);
                }
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (currentUser != null) ...[
                      KhCard(
                        color: AppColors.primaryTint,
                        borderColor: AppColors.primaryTintBorder,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        onTap: () {
                          final route = currentUser.isAdmin
                              ? AppRoutes.adminDashboard
                              : currentUser.isWorker
                                  ? AppRoutes.serviceProviderDashboard
                                  : AppRoutes.customerDashboard;
                          Navigator.pushReplacementNamed(context, route);
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: AppColors.primaryDark, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Signed in as ${currentUser.name} (${currentUser.role.displayName})',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                            const Text(
                              'Continue',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      loc.isUrdu
                          ? 'شروع کرنے کے لیے ایک منتخب کریں۔ آپ بعد میں نئے نمبر سے دوسرا کردار بھی شامل کر سکتے ہیں۔'
                          : 'Pick one to get started. You can add the other role later with a new number.',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _RoleSelectionCard(
                      title: loc.needAService,
                      subtitle: loc.roleCustomer,
                      icon: Icons.person_outline_rounded,
                      iconBg: AppColors.primaryTint,
                      iconColor: AppColors.primary,
                      bullets: loc.isUrdu
                          ? const [
                              'تصدیق شدہ الیکٹریشن، پلمبر اور دیگر ماہرین بک کریں',
                              'تصاویر اور ویڈیوز کے ساتھ لائیو چیٹ',
                              'ہر کام پر 7 دن کی سروس گارنٹی',
                            ]
                          : const [
                              'Book verified electricians, plumbers and more',
                              'Live chat with photos and videos',
                              '7-day guarantee on every job',
                            ],
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.phoneSignIn,
                          arguments: {'role': UserRole.customer},
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    _RoleSelectionCard(
                      title: loc.offerAService,
                      subtitle: loc.roleWorker,
                      icon: Icons.handyman_rounded,
                      iconBg: AppColors.primary,
                      iconColor: Colors.white,
                      bullets: loc.isUrdu
                          ? const [
                              'اپنے قریب کام کی درخواستیں حاصل کریں',
                              'ایڈمن سے تصدیق شدہ پروفائل اعتماد بڑھاتا ہے',
                              'اپنے ریٹس خود طے کریں، نقد ادائیگی پائیں',
                            ]
                          : const [
                              'Get job requests near you',
                              'Admin-verified profile builds trust',
                              'Set your own rates, get paid in cash',
                            ],
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.phoneSignIn,
                          arguments: {'role': UserRole.worker},
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      color: AppColors.primaryTint,
                      borderColor: AppColors.primaryTintBorder,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 24,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              loc.isUrdu
                                  ? 'کام ہب پر ہر ورکر کی ایڈمن ٹیم جانچ کرتی ہے: شناختی کارڈ، سیلفی اور ہنر کا ثبوت۔'
                                  : 'Every worker on KaamHub is checked by our admin team: CNIC, selfie and skill proof.',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, AppRoutes.login),
                          child: const Text(
                            'Email Sign In',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Text('·',
                            style: TextStyle(color: AppColors.textSecondary)),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(
                              context, AppRoutes.adminSignIn),
                          child: const Text(
                            'Admin Console',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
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

class _RoleSelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final List<String> bullets;
  final VoidCallback onTap;

  const _RoleSelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.bullets,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radius20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius20),
            border: Border.all(color: AppColors.cardBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, size: 26, color: iconColor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 66),
                child: Column(
                  children: bullets
                      .map(
                        (text) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  text,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
