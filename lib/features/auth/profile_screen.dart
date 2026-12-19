import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_locale_notifier.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';
import '../../services/location_service.dart';

/// Screen 23: Profile and settings screen matching KaamHub app screens.html.
class ProfileScreen extends StatefulWidget {
  final AuthNotifier authNotifier;
  final bool embedded;

  const ProfileScreen({
    super.key,
    required this.authNotifier,
    this.embedded = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final LocaleNotifier _localeNotifier = LocaleNotifier();
  bool _notificationsEnabled = true;

  void _showEditDialog() {
    final user = widget.authNotifier.currentUser;
    final nameCtrl = TextEditingController(text: user?.name ?? 'Ahmed Khan');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: KhInputBox(
          controller: nameCtrl,
          label: 'Full name',
          icon: Icons.person_outline_rounded,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await widget.authNotifier.updateProfile(
                name: nameCtrl.text.trim(),
              );
              if (mounted) setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final user = widget.authNotifier.currentUser;
    final name = (user?.name.isNotEmpty ?? false) ? user!.name : 'Ahmed Khan';
    final contact = (user?.phoneNumber.isNotEmpty ?? false)
        ? user!.phoneNumber
        : (user?.email ?? '+92 300 1234567');
    final cityName = LocationService().selectedCity.name;
    final isUrdu = _localeNotifier.isUrdu;

    final content = SafeArea(
      child: Column(
        children: [
          KhHeader(title: loc.profile, showBack: !widget.embedded),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      KhAvatar(
                        name: name,
                        imageUrl: user?.photoUrl,
                        size: 72,
                        backgroundColor: AppColors.primaryTint,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              contact,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    size: 14, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  cityName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: _showEditDialog,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppColors.cardBorder, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Card Group 1
                  KhCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _SettingsRow(
                          icon: Icons.location_on_outlined,
                          title: 'My addresses',
                          subtitle:
                              LocationService().streetAddress.isNotEmpty
                                  ? LocationService().streetAddress
                                  : 'Home · Farid Town',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.mapLocation),
                        ),
                        const Divider(indent: 14, endIndent: 14),
                        _SettingsRow(
                          icon: Icons.phone_outlined,
                          title: 'Emergency contacts',
                          subtitle: '2 saved · Rescue 1122',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.emergencyMode),
                        ),
                        const Divider(indent: 14, endIndent: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              const _SettingsIconBox(
                                  icon: Icons.notifications_none_rounded),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Notifications',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              KhSwitch(
                                value: _notificationsEnabled,
                                onChanged: (v) =>
                                    setState(() => _notificationsEnabled = v),
                              ),
                            ],
                          ),
                        ),
                        const Divider(indent: 14, endIndent: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              const _SettingsIconBox(
                                  icon: Icons.language_rounded),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Language',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                      color: AppColors.cardBorder, width: 1.5),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _LangTogglePill(
                                      label: 'English',
                                      selected: !isUrdu,
                                      onTap: () {
                                        _localeNotifier.setLanguage('en');
                                        setState(() {});
                                      },
                                    ),
                                    _LangTogglePill(
                                      label: 'اردو',
                                      selected: isUrdu,
                                      onTap: () {
                                        _localeNotifier.setLanguage('ur');
                                        setState(() {});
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
                  const SizedBox(height: 14),
                  // Card Group 2
                  KhCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _SettingsRow(
                          icon: Icons.headset_mic_outlined,
                          title: 'Help and support',
                          subtitle: 'Chat with our assistant',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.aiChatbot),
                        ),
                        const Divider(indent: 14, endIndent: 14),
                        _SettingsRow(
                          icon: Icons.verified_user_outlined,
                          title: '7-day guarantee',
                          subtitle: 'Claim a repair',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.guaranteeClaim),
                        ),
                        if (user?.role == UserRole.worker) ...[
                          const Divider(indent: 14, endIndent: 14),
                          _SettingsRow(
                            icon: Icons.badge_outlined,
                            title: 'Worker verification',
                            subtitle: 'Check documents & status',
                            onTap: () => Navigator.pushNamed(
                                context, AppRoutes.workerDocumentUpload),
                          ),
                        ],
                        const Divider(indent: 14, endIndent: 14),
                        _SettingsRow(
                          icon: Icons.description_outlined,
                          title: 'Terms and privacy',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.helpCenter),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Log out card
                  KhCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    onTap: () async {
                      await widget.authNotifier.signOut();
                      if (!context.mounted) return;
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.roleSelection,
                        (r) => false,
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.emergencyBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            size: 20,
                            color: AppColors.emergency,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          loc.signOut,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.emergency,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'KaamHub · Version 1.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: content,
    );
  }
}

class _SettingsIconBox extends StatelessWidget {
  final IconData icon;
  const _SettingsIconBox({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: AppColors.primary),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _SettingsIconBox(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _LangTogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
