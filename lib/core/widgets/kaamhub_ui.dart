import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_constants.dart';

/// Shared UI primitives implementing the KaamHub visual design system.
/// Matches the exact layout, spacing, radii, and colors from KaamHub app screens.

class KhBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const KhBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radius14),
      child: InkWell(
        onTap: onPressed ?? () => Navigator.maybePop(context),
        borderRadius: BorderRadius.circular(AppConstants.radius14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius14),
            border: Border.all(color: AppColors.cardBorder, width: 1),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class KhHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;

  const KhHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          if (showBack) ...[
            KhBackButton(onPressed: onBack),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class KhIconBoxButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool showDot;
  final Color? iconColor;
  final double size;

  const KhIconBoxButton({
    super.key,
    required this.icon,
    this.onTap,
    this.showDot = false,
    this.iconColor,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radius14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius14),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius14),
            border: Border.all(color: AppColors.cardBorder, width: 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 22, color: iconColor ?? AppColors.textPrimary),
              if (showDot)
                Positioned(
                  top: 9,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.emergency,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class KhAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double size;
  final Color backgroundColor;
  final Color textColor;
  final bool showOnlineDot;

  const KhAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 52,
    this.backgroundColor = AppColors.primaryTint,
    this.textColor = AppColors.primaryDark,
    this.showOnlineDot = false,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'KH';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: backgroundColor,
            ),
            child: ClipOval(
              child: hasImage
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _buildInitials(),
                    )
                  : _buildInitials(),
            ),
          ),
          if (showOnlineDot)
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: AppColors.onlineGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInitials() {
    return Center(
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class KhVerifiedBadge extends StatelessWidget {
  final String label;
  const KhVerifiedBadge({super.key, this.label = 'Verified'});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.verifiedBg,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 13,
            color: AppColors.verifiedText,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.verifiedText,
            ),
          ),
        ],
      ),
    );
  }
}

class KhStatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const KhStatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  factory KhStatusPill.approved([String label = 'Completed']) => KhStatusPill(
        label: label,
        backgroundColor: AppColors.primaryTint,
        textColor: AppColors.primaryDark,
      );

  factory KhStatusPill.pending([String label = 'Pending']) => KhStatusPill(
        label: label,
        backgroundColor: AppColors.amberBg,
        textColor: AppColors.amberText,
      );

  factory KhStatusPill.inProgress([String label = 'In progress']) => KhStatusPill(
        label: label,
        backgroundColor: AppColors.verifiedBg,
        textColor: AppColors.verifiedText,
      );

  factory KhStatusPill.rejected([String label = 'Dispute']) => KhStatusPill(
        label: label,
        backgroundColor: AppColors.emergencyBg,
        textColor: AppColors.emergencyDark,
      );

  factory KhStatusPill.muted([String label = 'Cancelled']) => KhStatusPill(
        label: label,
        backgroundColor: AppColors.surfaceAlt,
        textColor: AppColors.textSecondary,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class KhFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;

  const KhFilterPill({
    super.key,
    required this.label,
    required this.selected,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.cardBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KhCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final VoidCallback? onTap;

  const KhCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surface,
    this.borderColor = AppColors.cardBorder,
    this.borderWidth = 1,
    this.radius = AppConstants.radiusL,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: child,
        ),
      ),
    );
  }
}

class KhActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final double height;
  final bool isLoading;

  const KhActionButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.height = 52,
    this.isLoading = false,
  });

  factory KhActionButton.primary({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    double height = 52,
    bool isLoading = false,
  }) =>
      KhActionButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        height: height,
        isLoading: isLoading,
      );

  factory KhActionButton.amber({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    double height = 52,
  }) =>
      KhActionButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textPrimary,
        height: height,
      );

  factory KhActionButton.emergency({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    double height = 52,
    bool isLoading = false,
  }) =>
      KhActionButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.emergency,
        foregroundColor: Colors.white,
        height: height,
        isLoading: isLoading,
      );

  factory KhActionButton.mint({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    double height = 52,
  }) =>
      KhActionButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.primaryTint,
        foregroundColor: AppColors.primaryDark,
        height: height,
      );

  factory KhActionButton.outlined({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    Color foregroundColor = AppColors.textPrimary,
    Color borderColor = AppColors.cardBorder,
    double height = 52,
  }) =>
      KhActionButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.surface,
        foregroundColor: foregroundColor,
        borderColor: borderColor,
        height: height,
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppConstants.radius14),
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(AppConstants.radius14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConstants.radius14),
              border: borderColor != null
                  ? Border.all(color: borderColor!, width: 1.5)
                  : null,
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 20, color: foregroundColor),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: foregroundColor,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class KhBottomNavItem {
  final IconData icon;
  final String label;
  const KhBottomNavItem({required this.icon, required this.label});
}

class KhBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<KhBottomNavItem> items;

  const KhBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;
              final color = selected ? AppColors.primary : AppColors.textSecondary;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.icon, size: 22, color: color),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class KhInputBox extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final IconData? icon;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const KhInputBox({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.icon,
    this.suffix,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: icon != null
                ? Icon(icon, size: 20, color: AppColors.textSecondary)
                : null,
            suffixIcon: suffix,
            filled: true,
            fillColor: AppColors.surface,
          ),
        ),
      ],
    );
  }
}

class KhSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const KhSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: value ? AppColors.primary : AppColors.textMuted,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Decorative stylized map backdrop matching the clean warm map colors (#EEECE5 / #C9DEE6 / #D8E8D9)
/// used in mini-map cards (Tracking, Emergency, Job Request).
class KhStylizedMapBackdrop extends StatelessWidget {
  final bool showRoute;
  const KhStylizedMapBackdrop({super.key, this.showRoute = false});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _KhMapPainter(showRoute: showRoute),
      child: const SizedBox.expand(),
    );
  }
}

class _KhMapPainter extends CustomPainter {
  final bool showRoute;
  _KhMapPainter({required this.showRoute});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.mapLand,
    );

    // Canal / water ribbon
    final waterPath = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.68,
        size.width * 0.65,
        size.height * 0.78,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.84,
        size.width,
        size.height * 0.72,
      )
      ..lineTo(size.width, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.94,
        0,
        size.height * 0.86,
      )
      ..close();
    canvas.drawPath(waterPath, Paint()..color = AppColors.mapWater);

    // Park blocks
    final parkPaint = Paint()..color = AppColors.mapPark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.64, size.height * 0.11, 86, 40),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.05, size.height * 0.52, 72, 32),
        const Radius.circular(10),
      ),
      parkPaint,
    );

    // Roads
    final majorRoad = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final minorRoad = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.22),
      Offset(size.width, size.height * 0.29),
      majorRoad,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.46),
      Offset(size.width, size.height * 0.41),
      majorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.22, 0),
      Offset(size.width * 0.30, size.height),
      majorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.66, 0),
      Offset(size.width * 0.59, size.height),
      majorRoad,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.92),
      Offset(size.width, size.height * 0.14),
      minorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.46, 0),
      Offset(size.width * 0.48, size.height),
      minorRoad,
    );

    if (showRoute) {
      final routePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 4.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final route = Path()
        ..moveTo(size.width * 0.74, size.height * 0.26)
        ..quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.34,
          size.width * 0.42,
          size.height * 0.56,
        )
        ..quadraticBezierTo(
          size.width * 0.34,
          size.height * 0.72,
          size.width * 0.22,
          size.height * 0.76,
        );
      canvas.drawPath(route, routePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KhMapPainter oldDelegate) =>
      oldDelegate.showRoute != showRoute;
}

class KhMapPin extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const KhMapPin({
    super.key,
    required this.label,
    this.color = AppColors.primary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(60),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(width: 9, height: 9, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class KhBlueLocationDot extends StatelessWidget {
  const KhBlueLocationDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: AppColors.focusBlue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.focusBlue.withAlpha(55),
            spreadRadius: 6,
          ),
        ],
      ),
    );
  }
}
