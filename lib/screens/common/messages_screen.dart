import 'package:material_ui/material_ui.dart';

import '../../models/chat_message_model.dart';
import '../../models/inquiry_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_motion.dart';
import '../../widgets/motion_widgets.dart';
import '../../widgets/profile_avatar.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  String _searchQuery = '';
  bool _showUnreadOnly = false;
  final Map<String, Stream<List<ChatMessageModel>>> _messageStreams = {};

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  Stream<List<ChatMessageModel>> _streamFor(
    AppState appState,
    String inquiryId,
  ) {
    return _messageStreams.putIfAbsent(
      inquiryId,
      () => appState.streamMessagesForInquiry(inquiryId).asBroadcastStream(),
    );
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _initialsFor(String name) {
    final parts = name.trim().split(' ').where((w) => w.isNotEmpty).take(2);
    final res = parts.map((w) => w[0].toUpperCase()).join();
    return res.isEmpty ? 'U' : res;
  }

  String _timeLabel(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 2) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24 && now.day == dt.day) return '${diff.inHours}h';
    if (diff.inDays == 1 || (diff.inHours < 48 && now.day - dt.day == 1)) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.month}/${dt.day}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final isProvider = appState.isProviderLoggedIn;
    final user = appState.currentUser;
    final provider = appState.currentProvider;

    final userInitials = (user?.avatarInitials?.isNotEmpty == true)
        ? user!.avatarInitials!
        : _initialsFor(user?.name ?? 'U');

    final List<InquiryModel> allConversations = isProvider
        ? (provider != null
            ? appState.getProviderInquiries(provider.id)
            : <InquiryModel>[])
        : appState.getResidentInquiries();

    final totalUnread = appState.unreadMessageCount;

    final query = _searchQuery.trim().toLowerCase();
    final filteredConversations = allConversations.where((inquiry) {
      if (_showUnreadOnly && !appState.isConversationUnread(inquiry)) {
        return false;
      }
      if (query.isEmpty) return true;
      final otherName = (isProvider
              ? inquiry.residentName
              : inquiry.providerName)
          .toLowerCase();
      final serviceTitle = inquiry.serviceTitle.toLowerCase();
      return otherName.contains(query) || serviceTitle.contains(query);
    }).toList()
      ..sort(
        (a, b) => appState
            .getLastMessageTime(b)
            .compareTo(appState.getLastMessageTime(a)),
      );

    final subtitleText = totalUnread > 0
        ? '$totalUnread unread from ${isProvider ? 'residents' : 'providers'}'
        : '${allConversations.length} ${allConversations.length == 1 ? 'conversation' : 'conversations'}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Decorative background circles (matching Inquiries & Leads)
          Positioned(
            top: -60,
            right: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            top: -20,
            right: -80,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primarySoft.withValues(alpha: 0.08),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Messages',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x080F172A),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        userInitials,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Search Bar (subtle border & icon highlight on focus) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.microDuration),
                curve: AppMotion.microCurve,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isSearchFocused
                        ? AppColors.primary
                        : AppColors.cardBorder,
                    width: _isSearchFocused ? 1.5 : 1.0,
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: isProvider
                        ? 'Search residents or services'
                        : 'Search providers or services',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: _isSearchFocused
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── Filter Chips (All / Unread with sliding pill) ──
            SlidingChipBar<bool>(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              selectedValue: _showUnreadOnly,
              items: const [
                SlidingChipItem<bool>(value: false, label: 'All'),
                SlidingChipItem<bool>(value: true, label: 'Unread'),
              ],
              onSelected: (val) => setState(() => _showUnreadOnly = val),
            ),

            const SizedBox(height: 10),

            // ── Conversation List ──
            Expanded(
              child: filteredConversations.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(32, 0, 32, 80),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 30,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _showUnreadOnly
                                  ? 'No unread messages'
                                  : 'No messages yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _showUnreadOnly
                                  ? 'You\'re all caught up!'
                                  : (isProvider
                                      ? 'Resident conversations will appear here.'
                                      : 'Send an inquiry to start chatting with a provider.'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
                      itemCount: filteredConversations.length,
                      itemBuilder: (context, index) {
                        final inquiry = filteredConversations[index];
                        final localMessages = appState.getMessagesForInquiry(
                          inquiry,
                        );
                        return StreamBuilder<List<ChatMessageModel>>(
                          key: ValueKey(inquiry.id),
                          stream: _streamFor(appState, inquiry.id),
                          builder: (context, snapshot) {
                            final firestoreMsgs = snapshot.data ?? const [];
                            final Map<String, ChatMessageModel> merged = {
                              for (final m in localMessages) m.id: m,
                              for (final m in firestoreMsgs) m.id: m,
                            };
                            final messages = merged.values.toList()
                              ..sort(
                                (a, b) => a.createdAt.compareTo(b.createdAt),
                              );

                            if (firestoreMsgs.isNotEmpty) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) {
                                  appState.updateCachedMessages(
                                    inquiry.id,
                                    messages,
                                  );
                                }
                              });
                            }

                            final lastMsg = messages.isNotEmpty
                                ? messages.last
                                : null;
                            final otherName = isProvider
                                ? inquiry.residentName
                                : inquiry.providerName;
                            final otherInitials = _initialsFor(otherName);
                            final myRole = isProvider ? 'provider' : 'resident';
                            final isSentByMe =
                                lastMsg != null &&
                                lastMsg.senderRole == myRole;
                            final rawPreview = lastMsg != null
                                ? lastMsg.text
                                : (inquiry.message.isNotEmpty
                                    ? inquiry.message
                                    : inquiry.serviceTitle);
                            final previewText =
                                isSentByMe ? 'You: $rawPreview' : rawPreview;
                            final timeLabel = _timeLabel(
                              lastMsg?.createdAt ?? inquiry.createdAt,
                            );

                            int unreadCount = 0;
                            if (!appState.isInquiryRead(inquiry.id) &&
                                messages.isNotEmpty &&
                                messages.last.senderRole != myRole) {
                              for (int i = messages.length - 1; i >= 0; i--) {
                                if (messages[i].senderRole != myRole) {
                                  unreadCount++;
                                } else {
                                  break;
                                }
                              }
                            }
                            final isUnread = unreadCount > 0;

                            return StaggeredListItem(
                              key: ValueKey('${_showUnreadOnly}_${inquiry.id}'),
                              index: index,
                              child: PressScale(
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0A0F172A),
                                    blurRadius: 14,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () {
                                    appState.markInquiryRead(inquiry.id);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ChatScreen(inquiry: inquiry),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Circular Ice-Blue Avatar (+ green dot if unread)
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    ProfileAvatar(
                                      userId: !isProvider
                                          ? inquiry.providerId
                                          : null,
                                      radius: 25,
                                      isProvider: !isProvider,
                                      initials: otherInitials,
                                      backgroundColor: AppColors.primaryLight,
                                      foregroundColor: AppColors.primary,
                                    ),
                                    if (isUnread)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Container(
                                          width: 11,
                                          height: 11,
                                          decoration: BoxDecoration(
                                            color: AppColors.success,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 14),

                                // Content Column
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Name + Timestamp
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              otherName,
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            timeLabel,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: isUnread
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: isUnread
                                                  ? AppColors.primary
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),

                                      // Service Tag Pill
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLight,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          inquiry.serviceTitle,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(height: 6),

                                      // Message Preview + Unread Count Badge
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              previewText,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isUnread
                                                    ? FontWeight.w500
                                                    : FontWeight.w400,
                                                color: isUnread
                                                    ? AppColors.textPrimary
                                                    : AppColors.textSecondary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isUnread) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              width: 20,
                                              height: 20,
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '$unreadCount',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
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
    );
  }
}
