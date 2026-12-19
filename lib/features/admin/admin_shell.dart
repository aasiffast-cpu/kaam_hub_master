import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';

/// Shared responsive Admin Console shell matching Screens 31–35:
/// Fixed #0A4D38 sidebar (248px) on wide screens, Drawer on narrow screens,
/// and warm #F6F4EE content area with top search & notifications bar.
class AdminShell extends StatelessWidget {
  final int activeIndex;
  final String title;
  final String subtitle;
  final int pendingCount;
  final AuthNotifier? authNotifier;
  final String? backLabel;
  final VoidCallback? onBack;
  final ValueChanged<String>? onSearchChanged;
  final Widget child;

  const AdminShell({
    super.key,
    required this.activeIndex,
    required this.title,
    required this.subtitle,
    required this.child,
    this.pendingCount = 0,
    this.authNotifier,
    this.backLabel,
    this.onBack,
    this.onSearchChanged,
  });

  void _navigateToTab(BuildContext context, int idx) {
    if (idx == activeIndex) return;
    switch (idx) {
      case 0:
        Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
        break;
      case 1:
        Navigator.pushReplacementNamed(context, AppRoutes.adminVerifyQueue);
        break;
      case 2:
        Navigator.pushReplacementNamed(context, AppRoutes.adminUsers);
        break;
      case 3:
        Navigator.pushReplacementNamed(context, AppRoutes.adminRequests);
        break;
      case 4:
        Navigator.pushNamed(context, AppRoutes.aiChatbot);
        break;
      case 5:
        Navigator.pushNamed(context, AppRoutes.adminCategories);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 860;

        final sidebar = _AdminSidebar(
          activeIndex: activeIndex,
          pendingCount: pendingCount,
          onSelect: (idx) {
            if (!isWide) Navigator.pop(context);
            _navigateToTab(context, idx);
          },
          onSignOut: () async {
            await authNotifier?.signOut();
            if (context.mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.roleSelection,
                (route) => false,
              );
            }
          },
        );

        return Scaffold(
          backgroundColor: AppColors.background,
          drawer: isWide ? null : Drawer(child: sidebar),
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isWide) SizedBox(width: 248, child: sidebar),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 16,
                      vertical: isWide ? 28 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top bar
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!isWide) ...[
                                  Builder(
                                    builder: (ctx) => Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: KhIconBoxButton(
                                        icon: Icons.menu_rounded,
                                        onTap: () => Scaffold.of(ctx).openDrawer(),
                                      ),
                                    ),
                                  ),
                                ],
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                        height: 1.15,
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
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (backLabel != null && onBack != null) ...[
                                  TextButton(
                                    onPressed: onBack,
                                    child: Text(
                                      backLabel!,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (isWide)
                                  Container(
                                    width: 220,
                                    height: 44,
                                    margin: const EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.cardBorder,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: TextField(
                                      onChanged: onSearchChanged,
                                      style: const TextStyle(fontSize: 14),
                                      decoration: const InputDecoration(
                                        hintText: 'Search workers, bookings',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                                KhIconBoxButton(
                                  icon: Icons.notifications_none_rounded,
                                  showDot: true,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.notifications,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        child,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final int activeIndex;
  final int pendingCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onSignOut;

  const _AdminSidebar({
    required this.activeIndex,
    required this.pendingCount,
    required this.onSelect,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.handyman_rounded,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KaamHub',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Admin console',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.splashSubtleLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          _NavItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            selected: activeIndex == 0,
            onTap: () => onSelect(0),
          ),
          _NavItem(
            icon: Icons.verified_user_outlined,
            label: 'Verification queue',
            selected: activeIndex == 1,
            badge: pendingCount > 0 ? '$pendingCount' : null,
            onTap: () => onSelect(1),
          ),
          _NavItem(
            icon: Icons.group_outlined,
            label: 'Workers and customers',
            selected: activeIndex == 2,
            onTap: () => onSelect(2),
          ),
          _NavItem(
            icon: Icons.calendar_today_outlined,
            label: 'Bookings and claims',
            selected: activeIndex == 3,
            onTap: () => onSelect(3),
          ),
          _NavItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Support chats',
            selected: activeIndex == 4,
            onTap: () => onSelect(4),
          ),
          _NavItem(
            icon: Icons.settings_outlined,
            label: 'Settings',
            selected: activeIndex == 5,
            onTap: () => onSelect(5),
          ),

          const Spacer(),
          const Divider(color: Colors.white24, height: 24),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    'AD',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Super admin',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.splashSubtleLight,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                tooltip: 'Log out',
                onPressed: onSignOut,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final String? badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? Colors.white.withAlpha(36) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.mintLightText,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    height: 22,
                    constraints: const BoxConstraints(minWidth: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Center(
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final IconData icon;

  const AdminKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return KhCard(
      radius: AppConstants.radiusL,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
