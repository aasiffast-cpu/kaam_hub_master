import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/review_model.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/favorite_workers_service.dart';
import '../../services/firestore_review_service.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/mock_support_services.dart';
import '../../services/mock_worker_service.dart';
import 'chat_screen.dart';

/// Screen 12: Worker Profile screen matching KaamHub app screens.html.
class WorkerProfileScreen extends StatefulWidget {
  final String? workerId;
  final WorkerModel? initialWorker;
  final AuthNotifier? authNotifier;

  const WorkerProfileScreen({
    super.key,
    this.workerId,
    this.initialWorker,
    this.authNotifier,
  });

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  final MockWorkerService _mockWorkerService = MockWorkerService();
  final MockReviewService _mockReviewService = MockReviewService();
  final FavoriteWorkersService _favoritesService = FavoriteWorkersService();

  WorkerModel? _worker;
  List<ReviewModel> _reviews = [];
  bool _isLoading = true;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _loadWorker();
  }

  Future<void> _loadWorker() async {
    WorkerModel? worker = widget.initialWorker;
    if (worker == null && widget.workerId != null) {
      if (Firebase.apps.isNotEmpty) {
        worker = await FirestoreWorkerService().getWorkerById(widget.workerId!);
      }
      worker ??= await _mockWorkerService.getWorkerById(widget.workerId!);
    }

    List<ReviewModel> reviews = [];
    if (worker != null) {
      reviews = await _mockReviewService.getReviewsForWorker(worker.id);
    }

    if (mounted) {
      setState(() {
        _worker = worker;
        _reviews = reviews;
        _isFavorite =
            worker != null && _favoritesService.isFavorite(worker.id);
        _isLoading = false;
      });
    }

    if (worker != null) {
      _loadFavoriteState(worker.id);
    }
  }

  Future<void> _loadFavoriteState(String workerId) async {
    try {
      await _favoritesService.ensureLoaded();
      if (mounted) {
        setState(() => _isFavorite = _favoritesService.isFavorite(workerId));
      }
    } catch (_) {
      // Non-fatal if local preferences are unavailable.
    }
  }

  Future<void> _toggleFavorite() async {
    final worker = _worker;
    if (worker == null) return;
    final added = await _favoritesService.toggleFavorite(worker.id);
    if (!mounted) return;
    setState(() => _isFavorite = added);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        backgroundColor: added ? AppColors.primary : AppColors.textPrimary,
        content: Text(
          added
              ? '${worker.displayName} saved to Book Again favorites.'
              : '${worker.displayName} removed from favorites.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final worker = _worker;
    if (worker == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              const KhHeader(title: 'Worker profile'),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_off_outlined,
                            size: 60, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        const Text(
                          'Worker profile not found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        KhActionButton.primary(
                          label: 'Go back',
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final skills = worker.subCategories.isNotEmpty
        ? worker.subCategories
        : [worker.serviceCategory, 'Installation', 'Repair', 'Maintenance'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: 'Worker profile',
              trailing: KhIconBoxButton(
                icon: _isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                onTap: _toggleFavorite,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KhAvatar(
                          name: worker.displayName,
                          imageUrl: worker.profileImageUrl,
                          size: 76,
                          backgroundColor: AppColors.primaryTint,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                worker.displayName,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (worker.isVerified)
                                    const KhVerifiedBadge(),
                                  if (worker.averageRating >= 4.7)
                                    const KhStatusPill(
                                      label: 'Top rated',
                                      backgroundColor: AppColors.amberBg,
                                      textColor: AppColors.amberText,
                                      icon: Icons.star_rounded,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${worker.serviceCategory} · ${worker.city}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            value: worker.averageRating.toStringAsFixed(1),
                            label: 'Rating',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            value: '${worker.completedJobsCount}',
                            label: 'Jobs done',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            value: '${worker.experienceYears} yrs',
                            label: 'Experience',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    KhCard(
                      color: AppColors.primaryTint,
                      borderColor: AppColors.primaryTintBorder,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 22,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Visit charge Rs ${worker.startingRate.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Final price is agreed in chat after inspection.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'About',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${skills.join(", ")} specialist serving ${worker.serviceAreas.isNotEmpty ? worker.serviceAreas.join(", ") : worker.city}. Arrives on time with own tools.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textBody,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: skills
                          .map((s) => KhFilterPill(label: s, selected: false))
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Verified by KaamHub',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const _VerifiedCheckRow(text: 'CNIC checked by admin'),
                          const SizedBox(height: 8),
                          const _VerifiedCheckRow(
                              text: 'Selfie matched with CNIC'),
                          const SizedBox(height: 8),
                          _VerifiedCheckRow(
                            text:
                                '${worker.serviceCategory} skill proof reviewed',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Reviews',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${worker.reviewCount} total',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (Firebase.apps.isNotEmpty)
                      StreamBuilder<List<ReviewModel>>(
                        stream: FirestoreReviewService()
                            .reviewsForWorkerStream(worker.id),
                        builder: (context, snap) {
                          final list = (snap.data != null && snap.data!.isNotEmpty)
                              ? snap.data!
                              : _reviews;
                          return _buildReviewsList(list);
                        },
                      )
                    else
                      _buildReviewsList(_reviews),
                  ],
                ),
              ),
            ),
            // Sticky Bottom Bar
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.cardBorder),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: KhActionButton.outlined(
                      label: 'Chat',
                      icon: Icons.chat_bubble_outline_rounded,
                      foregroundColor: AppColors.primary,
                      borderColor: AppColors.primary,
                      onPressed: () {
                        final user = widget.authNotifier?.currentUser;
                        ChatScreen.openConversation(
                          context,
                          authNotifier: widget.authNotifier,
                          customerId: user?.uid ?? 'cust_1',
                          workerId: worker.userId.isNotEmpty
                              ? worker.userId
                              : worker.id,
                          requestId: 'profile_${worker.id}',
                          customerName: user?.name ?? 'Customer',
                          workerName: worker.displayName,
                          otherPartyName: worker.displayName,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: KhActionButton.primary(
                      label: 'Book now',
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.createRequest,
                          arguments: {
                            'category': worker.serviceCategory,
                            'worker': worker,
                          },
                        );
                      },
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

  Widget _buildReviewsList(List<ReviewModel> reviews) {
    final display = reviews.isNotEmpty
        ? reviews
        : [
            ReviewModel(
              id: 'sample_1',
              requestId: 'req_1',
              customerId: 'c1',
              customerName: 'Sana R.',
              workerId: _worker?.id ?? '',
              rating: 5,
              comment:
                  'Fixed the problem in one visit. Very polite and cleaned up after.',
              createdAt: DateTime.now().subtract(const Duration(days: 2)),
            ),
          ];

    return Column(
      children: display
          .map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KhCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KhAvatar(
                          name: r.customerName,
                          size: 36,
                          backgroundColor: AppColors.amberBg,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.customerName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Row(
                                children: List.generate(
                                  5,
                                  (i) => Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: i < r.rating.round()
                                        ? AppColors.accent
                                        : AppColors.cardBorder,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          'Verified job',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (r.comment != null && r.comment!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        r.comment!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textBody,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return KhCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedCheckRow extends StatelessWidget {
  final String text;
  const _VerifiedCheckRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_rounded, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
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
    );
  }
}
