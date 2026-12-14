import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/message_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/mock_chat_service.dart';
import 'chat_screen.dart';

/// Real-time Message Lobby / Conversations list for both Customer and Service Provider.
class ChatListScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const ChatListScreen({super.key, this.authNotifier});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final FirebaseChatService _firebaseChatService = FirebaseChatService();
  final MockChatService _mockChatService = MockChatService();

  List<ConversationModel> _mockConversations = [];
  bool _isLoadingMock = true;

  String get _currentUserId =>
      widget.authNotifier?.currentUser?.uid ?? 'customer_demo_001';

  bool get _isFirebaseActive => Firebase.apps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (!_isFirebaseActive) {
      _loadMockConversations();
    }
  }

  Future<void> _loadMockConversations() async {
    setState(() => _isLoadingMock = true);
    final convs = await _mockChatService.getConversationsForUser(_currentUserId);
    if (mounted) {
      setState(() {
        _mockConversations = convs;
        _isLoadingMock = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isFirebaseActive) {
      return StreamBuilder<List<ConversationModel>>(
        stream: _firebaseChatService.conversationsStream(_currentUserId),
        builder: (context, snapshot) {
          final convs = snapshot.data ?? [];

          return Scaffold(
            appBar: AppBar(
              title: const Text('Message Lobby'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => setState(() {}),
                ),
              ],
            ),
            body: snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : convs.isEmpty
                    ? _buildEmptyLobbyState()
                    : ListView.separated(
                        padding: AppConstants.paddingScreen,
                        itemCount: convs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final conv = convs[index];
                          final otherName = conv.otherPartyName(_currentUserId);
                          return _ConversationCard(
                            conversation: conv,
                            otherPartyName: otherName,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    conversationId: conv.id,
                                    otherPartyName: otherName,
                                    authNotifier: widget.authNotifier,
                                  ),
                                ),
                              );
                              setState(() {});
                            },
                          );
                        },
                      ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Message Lobby'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadMockConversations,
          ),
        ],
      ),
      body: _isLoadingMock
          ? const Center(child: CircularProgressIndicator())
          : _mockConversations.isEmpty
              ? _buildEmptyLobbyState()
              : RefreshIndicator(
                  onRefresh: _loadMockConversations,
                  child: ListView.separated(
                    padding: AppConstants.paddingScreen,
                    itemCount: _mockConversations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final conv = _mockConversations[index];
                      final otherName = conv.otherPartyName(_currentUserId);
                      return _ConversationCard(
                        conversation: conv,
                        otherPartyName: otherName,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                conversationId: conv.id,
                                otherPartyName: otherName,
                                authNotifier: widget.authNotifier,
                              ),
                            ),
                          );
                          _loadMockConversations();
                        },
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyLobbyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 56,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 16),
          Text(
            'No conversations in Lobby',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Message a service provider or customer to start chatting.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  final ConversationModel conversation;
  final String otherPartyName;
  final VoidCallback onTap;

  const _ConversationCard({
    required this.conversation,
    required this.otherPartyName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withAlpha(20),
                child: Text(
                  otherPartyName.isNotEmpty
                      ? otherPartyName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          otherPartyName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (conversation.lastMessageAt != null)
                          Text(
                            _formatTime(conversation.lastMessageAt!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      conversation.lastMessage?.isNotEmpty == true
                          ? conversation.lastMessage!
                          : 'Chat started. Send a message!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (conversation.requestId != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.link_rounded,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Request #${conversation.requestId}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
