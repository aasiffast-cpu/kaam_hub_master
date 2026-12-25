import 'dart:convert';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_constants.dart';

/// Safely renders either a remote HTTPS URL (Cloudinary / Firebase Storage) or
/// a Base64 Data URI (`data:image/...;base64,...`) without crashing on either
/// Web or Mobile.
class SmartMediaImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget? fallback;

  const SmartMediaImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      return fallback ?? _defaultFallback();
    }

    if (trimmed.startsWith('data:')) {
      try {
        final commaIdx = trimmed.indexOf(',');
        if (commaIdx == -1) return fallback ?? _defaultFallback();
        final bytes = base64Decode(trimmed.substring(commaIdx + 1));
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, _, _) => fallback ?? _defaultFallback(),
        );
      } catch (_) {
        return fallback ?? _defaultFallback();
      }
    }

    return Image.network(
      trimmed,
      fit: fit,
      errorBuilder: (_, _, _) => fallback ?? _defaultFallback(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        );
      },
    );
  }

  Widget _defaultFallback() => const Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 28,
          color: AppColors.textSecondary,
        ),
      );
}

/// Opens a full-screen pinch-to-zoom preview dialog for photos and documents.
Future<void> showMediaZoomDialog(
  BuildContext context, {
  required String url,
  String title = 'Preview',
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 520, minHeight: 240),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppConstants.radius14),
                ),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: SmartMediaImage(
                    url: url,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Horizontal strip showing uploaded booking/problem photos with tap-to-zoom.
class BookingPhotosStrip extends StatelessWidget {
  final List<String> photoUrls;
  final String title;

  const BookingPhotosStrip({
    super.key,
    required this.photoUrls,
    this.title = 'Attached photos',
  });

  @override
  Widget build(BuildContext context) {
    final validUrls = photoUrls.where((u) => u.trim().isNotEmpty).toList();
    if (validUrls.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: validUrls.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final url = validUrls[idx];
              return GestureDetector(
                onTap: () => showMediaZoomDialog(
                  context,
                  url: url,
                  title: '$title ${idx + 1}',
                ),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SmartMediaImage(url: url, fit: BoxFit.cover),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
