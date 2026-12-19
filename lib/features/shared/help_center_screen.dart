import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';

/// Help center / FAQ screen for KaamHub users featuring KaamHub Support Assistant.
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Help center'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppConstants.radius20),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.support_agent_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'KaamHub Support',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Helpline: 0300-KAAMHUB',
                          style: TextStyle(
                            color: AppColors.splashSubtleLight,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Email: asifhavelilakha@gmail.com',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Mon–Sat · 9 AM – 9 PM',
                          style: TextStyle(
                            color: AppColors.splashSubtleLight,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KhCard(
                    color: AppColors.primaryTint,
                    borderColor: AppColors.primaryTintBorder,
                    onTap: () => Navigator.pushNamed(context, AppRoutes.aiChatbot),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppConstants.radius14),
                          ),
                          child: const Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ask KaamHub Assistant',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Instant help for bookings, quotes, and troubleshooting.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.primaryDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Frequently asked questions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._faqs.map(
                    (faq) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: KhCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(bottom: 12),
                          shape: const Border(),
                          title: Text(
                            faq['q']!,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          children: [
                            Text(
                              faq['a']!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  KhCard(
                    color: AppColors.verifiedBg,
                    borderColor: AppColors.verifiedBg,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              color: AppColors.verifiedText,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Verification & trust policy',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.verifiedText,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'All workers submit valid CNIC (front & back), selfie with CNIC, and Police Clearance. '
                          'Our admin team reviews every document before approving a worker profile.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textBody,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KhCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.description_outlined, color: AppColors.primary),
                          title: const Text('Terms of Service', style: TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Terms of Service — coming soon')),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                          title: const Text('Privacy Policy', style: TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Privacy Policy — coming soon')),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.delete_forever_outlined, color: AppColors.emergency),
                          title: const Text(
                            'Request account deletion',
                            style: TextStyle(color: AppColors.emergency, fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.emergency),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Account Deletion'),
                                content: const Text(
                                  'To delete your account and associated data, please contact support@kaamhub.pk with your registered phone number. '
                                  'Your request will be processed within 7 business days.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const List<Map<String, String>> _faqs = [
  {
    'q': 'How do I book a service?',
    'a':
        'Browse workers by category or search. Open a worker profile, tap "Book service", fill in the details, and submit your booking.',
  },
  {
    'q': 'Is it safe to share my address?',
    'a':
        'Your address is only shared with the specific service provider assigned to your booking. It is never publicly visible.',
  },
  {
    'q': 'How are workers verified?',
    'a':
        'Every worker submits CNIC (front and back), selfie with CNIC, and Police Clearance. Our admin team reviews these before approving the profile.',
  },
  {
    'q': 'How do I pay for services?',
    'a':
        'Payments are made directly to the worker in cash once the job is completed.',
  },
  {
    'q': 'Can I cancel a booking?',
    'a':
        'Yes. Open the booking before work starts and choose "Cancel Request" with your reason.',
  },
  {
    'q': 'What if there is an issue with the work?',
    'a':
        'You can file a Guarantee Claim within 7 days of completion or report the issue directly from the booking details screen.',
  },
];
