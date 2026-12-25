import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/message_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/cloud_media_storage_service.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/mock_chat_service.dart';

/// Screen 20: Live chat screen matching KaamHub app screens.html.
class ChatScreen extends StatefulWidget {
  final String conversationId;
  final String otherPartyName;
  final AuthNotifier? authNotifier;

  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.otherPartyName,
    this.authNotifier,
  });

  /// Creates or opens a live Firestore (or mock offline) conversation before navigating.
  static Future<void> openConversation(
    BuildContext context, {
    AuthNotifier? authNotifier,
    required String customerId,
    required String workerId,
    required String requestId,
    required String customerName,
    required String workerName,
    required String otherPartyName,
  }) async {
    String convId = 'conv_${requestId}_${customerId}_$workerId';
    if (Firebase.apps.isNotEmpty) {
      try {
        convId = await FirebaseChatService().getOrCreateConversation(
          customerId: customerId,
          workerId: workerId,
          requestId: requestId,
          customerName: customerName,
          workerName: workerName,
        );
      } catch (e) {
        debugPrint('[ChatScreen] getOrCreateConversation error: $e');
      }
    } else {
      try {
        final conv = await MockChatService().getOrCreateConversation(
          customerId: customerId,
          workerId: workerId,
          requestId: requestId,
          customerName: customerName,
          workerName: workerName,
        );
        if (conv != null) convId = conv.id;
      } catch (_) {}
    }

    if (!context.mounted) return;
    await Navigator.pushNamed(
      context,
      AppRoutes.chatConversation,
      arguments: {
        'conversationId': convId,
        'otherPartyName': otherPartyName,
      },
    );
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final MockChatService _mockChatService = MockChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<MessageModel> _mockMessages = [];
  bool _isSending = false;

  static const List<String> _quickReplies = [
    'Okay',
    'Where are you?',
    'Call me',
  ];

  String get _currentUserId {
    final uid = widget.authNotifier?.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) return uid;
    if (Firebase.apps.isNotEmpty) {
      final fbUid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
      if (fbUid != null && fbUid.isNotEmpty) return fbUid;
    }
    return 'cust_1';
  }

  String get _currentUserName {
    final name = widget.authNotifier?.currentUser?.name;
    if (name != null && name.isNotEmpty) return name;
    if (Firebase.apps.isNotEmpty) {
      final fbName = fb_auth.FirebaseAuth.instance.currentUser?.displayName;
      if (fbName != null && fbName.isNotEmpty) return fbName;
    }
    return 'KaamHub User';
  }

  bool get _isFirebaseActive => Firebase.apps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isFirebaseActive) {
      FirebaseChatService()
          .markAsRead(widget.conversationId, _currentUserId)
          .catchError((_) {});
    } else {
      _loadMockMessages();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMockMessages() async {
    try {
      final messages = await _mockChatService.getMessages(
        conversationId: widget.conversationId,
        requestingUserId: _currentUserId,
      );
      if (mounted) {
        setState(() => _mockMessages = messages);
        _scrollToBottom();
      }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendText([String? preset]) async {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty || _isSending) return;
    if (preset == null) _messageController.clear();

    setState(() => _isSending = true);
    try {
      final msg = MessageModel(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: widget.conversationId,
        senderId: _currentUserId,
        senderName: _currentUserName,
        text: text,
        createdAt: DateTime.now(),
      );
      if (_isFirebaseActive) {
        await FirebaseChatService().sendMessage(
          conversationId: widget.conversationId,
          message: msg,
        );
      } else {
        await _mockChatService.sendMessage(
          conversationId: widget.conversationId,
          senderId: _currentUserId,
          senderName: _currentUserName,
          text: text,
        );
        await _loadMockMessages();
      }
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Could not send message: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _attachMedia({bool isVideo = false}) {
    ImagePickerService.showPickerSheet(
      context: context,
      title: isVideo ? 'Share Video' : 'Share Photo',
      onImageSelected: (url) async {
        try {
          final msgId = 'msg_${DateTime.now().millisecondsSinceEpoch}';
          final uploadedUrl = await CloudMediaStorageService().uploadChatMedia(
            conversationId: widget.conversationId,
            messageId: msgId,
            mediaDataUrl: url,
            senderId: _currentUserId,
            isVideo: isVideo,
          );
          final msg = MessageModel(
            id: msgId,
            conversationId: widget.conversationId,
            senderId: _currentUserId,
            senderName: _currentUserName,
            text: isVideo ? 'Shared a video' : 'Shared a photo',
            imageUrl: isVideo ? null : uploadedUrl,
            videoUrl: isVideo ? uploadedUrl : null,
            type: isVideo ? MessageType.video : MessageType.image,
            createdAt: DateTime.now(),
          );
          if (_isFirebaseActive) {
            await FirebaseChatService().sendMessage(
              conversationId: widget.conversationId,
              message: msg,
            );
          } else {
            await _mockChatService.sendMessage(
              conversationId: widget.conversationId,
              senderId: _currentUserId,
              senderName: _currentUserName,
              text: msg.text,
              imageUrl: uploadedUrl,
            );
            await _loadMockMessages();
          }
          _scrollToBottom();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.error,
                content: Text('Could not send media: $e'),
              ),
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // White Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                children: [
                  const KhBackButton(),
                  const SizedBox(width: 10),
                  KhAvatar(
                    name: widget.otherPartyName,
                    size: 44,
                    backgroundColor: AppColors.primaryTint,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.otherPartyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Row(
                          children: [
                            CircleAvatar(
                              radius: 4,
                              backgroundColor: AppColors.onlineGreen,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Online · Verified',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  KhIconBoxButton(
                    icon: Icons.phone_outlined,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Calling ${widget.otherPartyName}...'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Mint Booking Context Bar
            GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRoutes.requestDetail,
                  arguments: {'requestId': 'req_1', 'isWorkerView': false},
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                color: AppColors.primaryTint,
                child: const Row(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 16, color: AppColors.primaryDark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Active booking · Tap to track status',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        size: 18, color: AppColors.primaryDark),
                  ],
                ),
              ),
            ),
            // Messages
            Expanded(
              child: _isFirebaseActive
                  ? StreamBuilder<List<MessageModel>>(
                      stream: FirebaseChatService()
                          .messagesStream(widget.conversationId),
                      builder: (context, snap) {
                        if (snap.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Could not load live messages: ${snap.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          );
                        }
                        if (snap.connectionState == ConnectionState.waiting &&
                            !snap.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primary),
                          );
                        }
                        final msgs = snap.data ?? [];
                        return _buildMessageList(msgs);
                      },
                    )
                  : _buildMessageList(_mockMessages),
            ),
            // Quick Replies + Composer
            Container(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _quickReplies.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        return Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: () => _sendText(_quickReplies[i]),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _quickReplies[i],
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.primaryTint,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => _attachMedia(),
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(Icons.add_rounded,
                                  color: AppColors.primary, size: 22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: TextField(
                              controller: _messageController,
                              onSubmitted: (_) => _sendText(),
                              decoration: InputDecoration(
                                hintText: 'Message',
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: const BorderSide(
                                    color: AppColors.cardBorder,
                                    width: 1.5,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: const BorderSide(
                                    color: AppColors.cardBorder,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.camera_alt_outlined,
                              color: AppColors.primary),
                          onPressed: () => _attachMedia(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.videocam_outlined,
                              color: AppColors.primary),
                          onPressed: () => _attachMedia(isVideo: true),
                        ),
                        Material(
                          color: AppColors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => _sendText(),
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(Icons.send_rounded,
                                  color: Colors.white, size: 20),
                            ),
                          ),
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

  Widget _buildMessageList(List<MessageModel> messages) {
    if (messages.isEmpty) {
      return const Center(
        child: Text(
          'Say Assalam o Alaikum to start chatting.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      itemCount: messages.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Today',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          );
        }
        final msg = messages[idx - 1];
        final isMe = msg.senderId == _currentUserId;
        final timeStr =
            '${msg.createdAt.hour > 12 ? msg.createdAt.hour - 12 : (msg.createdAt.hour == 0 ? 12 : msg.createdAt.hour)}:${msg.createdAt.minute.toString().padLeft(2, '0')} ${msg.createdAt.hour >= 12 ? 'PM' : 'AM'}';

        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 276),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 16),
              ),
              border: isMe
                  ? null
                  : Border.all(color: AppColors.cardBorder, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (msg.imageUrl != null && msg.imageUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      msg.imageUrl!,
                      height: 140,
                      width: 224,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        width: 220,
                        color: AppColors.surfaceMuted,
                        child: const Icon(Icons.image_outlined,
                            color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 15,
                      color: isMe ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isMe
                        ? AppColors.splashSubtleLight
                        : AppColors.textSecondary,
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
