import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_review_service.dart';
import '../../services/mock_support_services.dart';

/// Screen 16: Rate worker screen matching KaamHub app screens.html.
class ReviewScreen extends StatefulWidget {
  final String requestId;
  final String workerId;
  final String workerName;
  final AuthNotifier? authNotifier;

  const ReviewScreen({
    super.key,
    required this.requestId,
    required this.workerId,
    required this.workerName,
    this.authNotifier,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final MockReviewService _mockReviewService = MockReviewService();
  final TextEditingController _commentController = TextEditingController();

  int _rating = 5;
  final Set<String> _selectedTags = {'On time', 'Professional'};
  bool _isSubmitting = false;

  static const List<String> _tags = [
    'On time',
    'Professional',
    'Clean work',
    'Fair price',
    'Good communication',
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingLabel {
    switch (_rating) {
      case 5:
        return 'Excellent';
      case 4:
        return 'Good';
      case 3:
        return 'Average';
      case 2:
        return 'Fair';
      default:
        return 'Needs improvement';
    }
  }

  Future<void> _submitReview() async {
    setState(() => _isSubmitting = true);
    final user = widget.authNotifier?.currentUser;
    final tagPrefix =
        _selectedTags.isNotEmpty ? '[${_selectedTags.join(', ')}] ' : '';
    final fullComment = '$tagPrefix${_commentController.text.trim()}'.trim();

    try {
      if (Firebase.apps.isNotEmpty) {
        await FirestoreReviewService().submitReview(
          requestId: widget.requestId,
          customerId: user?.uid ?? 'customer_guest',
          customerName: user?.name ?? 'Customer',
          workerId: widget.workerId,
          rating: _rating.toDouble(),
          comment: fullComment.isEmpty ? null : fullComment,
        );
      } else {
        await _mockReviewService.submitReview(
          requestId: widget.requestId,
          customerId: user?.uid ?? 'customer_guest',
          customerName: user?.name ?? 'Customer',
          workerId: widget.workerId,
          rating: _rating.toDouble(),
          comment: fullComment.isEmpty ? null : fullComment,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.primary,
          content: Text('Thank you! Your review has been submitted.'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Could not submit review: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Rate your service'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          KhAvatar(
                            name: widget.workerName,
                            size: 72,
                            backgroundColor: AppColors.verifiedBg,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'How was ${widget.workerName}’s work?',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Booking ${widget.requestId}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        final star = i + 1;
                        return GestureDetector(
                          onTap: () => setState(() => _rating = star),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.star_rounded,
                              size: 42,
                              color: star <= _rating
                                  ? AppColors.accent
                                  : AppColors.cardBorder,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _ratingLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'What went well?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags.map((tag) {
                        final selected = _selectedTags.contains(tag);
                        return KhFilterPill(
                          label: tag,
                          selected: selected,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedTags.remove(tag);
                              } else {
                                _selectedTags.add(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _commentController,
                      label: 'Write a review (optional)',
                      hintText: 'Share your experience with the worker...',
                      maxLines: 4,
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      color: AppColors.primaryTint,
                      borderColor: AppColors.primaryTintBorder,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Something not right? Claim your 7-day guarantee instead.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                AppRoutes.guaranteeClaim,
                                arguments: {
                                  'requestId': widget.requestId,
                                  'workerName': widget.workerName,
                                },
                              );
                            },
                            child: const Text(
                              'Claim',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: KhActionButton.primary(
                label: 'Submit review',
                isLoading: _isSubmitting,
                onPressed: _submitReview,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
