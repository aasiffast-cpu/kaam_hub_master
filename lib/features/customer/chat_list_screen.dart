import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/message_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/mock_chat_service.dart';

/// Screen 19: Chat list matching KaamHub app screens.html.
class ChatListScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final bool embedded;

  const ChatListScreen({
    super.key,
    this.authNotifier,
    this.embedded = false,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final MockChatService _mockChatService = MockChatService();
  final TextEditingController _searchController = TextEditingController();

  List<ConversationModel> _mockConversations = [];
  String _searchQuery = '';

  String get _currentUserId {
    final uid = widget.authNotifier?.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) return uid;
    if (Firebase.apps.isNotEmpty) {
      final fbUid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
      if (fbUid != null && fbUid.isNotEmpty) return fbUid;
    }
    return 'cust_1';
  }

  bool get _isFirebaseActive => Firebase.apps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadMockConversations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMockConversations() async {
    final convs = await _mockChatService.getConversationsForUser(_currentUserId);
    if (mounted) {
      setState(() => _mockConversations = convs);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    final body = SafeArea(
      child: Column(
        children: [
          KhHeader(title: loc.chats, showBack: !widget.embedded),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: KhInputBox(
              controller: _searchController,
              hintText: loc.isUrdu ? 'چیٹس تلاش کریں' : 'Search chats',
              icon: Icons.search_rounded,
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),
          Expanded(
            child: _isFirebaseActive
                ? StreamBuilder<List<ConversationModel>>(
                    stream: FirebaseChatService()
                        .conversationsStream(_currentUserId),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        debugPrint(
                            '[ChatListScreen] conversationsStream error: ${snap.error}');
                        return _buildList(
                          _mockConversations,
                          loc,
                          statusBanner:
                              'Live Firestore chat index/rules note: ${snap.error}',
                        );
                      }
                      if (snap.connectionState == ConnectionState.waiting &&
                          !snap.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary),
                        );
                      }
                      final convs = snap.data ?? [];
                      return _buildList(convs, loc);
                    },
                  )
                : _buildList(_mockConversations, loc),
          ),
        ],
      ),
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: body,
    );
  }

  Widget _buildList(
    List<ConversationModel> conversations,
    AppLocalizations loc, {
    String? statusBanner,
  }) {
    final q = _searchQuery.toLowerCase();
    final filtered = conversations.where((c) {
      if (q.isEmpty) return true;
      return c.workerName.toLowerCase().contains(q) ||
          c.customerName.toLowerCase().contains(q) ||
          (c.lastMessage ?? '').toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        // Pinned Support Assistant Card
        KhCard(
          radius: AppConstants.radius16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => Navigator.pushNamed(context, AppRoutes.aiChatbot),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.smart_toy_outlined,
                  size: 24,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'KaamHub Support Assistant',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const Text(
                          'Now',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Ask about bookings, payments, guarantee',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (statusBanner != null) ...[
          KhCard(
            color: AppColors.amberBg,
            borderColor: AppColors.amberBorder,
            padding: const EdgeInsets.all(12),
            child: Text(
              statusBanner,
              style: const TextStyle(fontSize: 12, color: AppColors.amberText),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No conversations yet. Tap Chat on a worker or booking to start live messaging.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ),
          ),
        ...List.generate(filtered.length, (idx) {
          final conv = filtered[idx];
          final otherName = conv.otherPartyName(_currentUserId);
          final avatarBg = idx % 3 == 0
              ? AppColors.primaryTint
              : idx % 3 == 1
                  ? AppColors.verifiedBg
                  : AppColors.amberBg;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KhCard(
              radius: AppConstants.radius16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRoutes.chatConversation,
                  arguments: {
                    'conversationId': conv.id,
                    'otherPartyName': otherName,
                  },
                );
              },
              child: Row(
                children: [
                  KhAvatar(
                    name: otherName,
                    size: 52,
                    backgroundColor: avatarBg,
                    showOnlineDot: idx == 0,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                otherName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              _formatTime(conv.lastMessageAt),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                conv.lastMessage ?? 'Tap to chat',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: idx == 0
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: idx == 0
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            if (idx == 0)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                constraints: const BoxConstraints(minWidth: 22),
                                height: 22,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Center(
                                  child: Text(
                                    '2',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        KhCard(
          color: AppColors.primaryTint,
          borderColor: AppColors.primaryTintBorder,
          padding: const EdgeInsets.all(12),
          child: const Row(
            children: [
              Icon(Icons.videocam_outlined,
                  size: 20, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Share photos and videos in any chat to show the problem clearly.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return 'Today';
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $suffix';
  }
}
