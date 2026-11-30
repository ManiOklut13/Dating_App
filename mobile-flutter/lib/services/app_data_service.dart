import 'package:flutter/material.dart';
import '../models/chat_profile_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppDataService extends ChangeNotifier {
  AppDataService();
  static AppDataService? _instance;
  static AppDataService get instance => _instance ??= AppDataService();

  UserProfileModel? _userProfile;
  bool _isLoadingProfile = true;

  UserProfileModel? get userProfile => _userProfile;
  bool get isLoadingProfile => _isLoadingProfile;

  Future<void> fetchUserProfile() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        _isLoadingProfile = false;
        notifyListeners();
        return;
      }

      final resp = await Supabase.instance.client
          .from('user_profiles')
          .select()
          .eq('user_id', session.user.id)
          .single();

      _userProfile = UserProfileModel.fromMap(resp);
      _isLoadingProfile = false;
      notifyListeners();
    } catch (e) {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  Future<void> updateUserProfile(UserProfileModel updated) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      await Supabase.instance.client
          .from('user_profiles')
          .update(updated.toMap())
          .eq('user_id', session.user.id);

      _userProfile = updated;
      notifyListeners();
    } catch (e) {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  void toggleInterest(String interest) {
    if (_userProfile == null) return;
    final currentInterests = List<String>.from(_userProfile!.interests);
    if (currentInterests.contains(interest)) {
      currentInterests.remove(interest);
    } else {
      currentInterests.add(interest);
    }
    _userProfile = _userProfile!.copyWith(interests: currentInterests);
    fetchUserProfile();
    notifyListeners();
  }

  Future<void> setUserLocation(double latitude, double longitude) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      await Supabase.instance.client.rpc('fn_set_user_location', params: {
        'p_user_id': session.user.id,
        'p_latitude': latitude,
        'p_longitude': longitude,
      });

      await fetchUserProfile();
    } catch (e) {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  Future<void> recordSwipe({
    required String targetUserId,
    required String actionType,
    bool isMessageRequest = false,
  }) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      await Supabase.instance.client.rpc('fn_record_swipe', params: {
        'p_actor_user_id': session.user.id,
        'p_target_user_id': targetUserId,
        'p_action_type': actionType,
        'p_is_message_request': isMessageRequest,
      });

      notifyListeners();
    } catch (e) {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  // ── Conversations ──────────────────────────────────────────────
  List<ChatConversationModel> _conversations = [];
  bool _isLoadingConversations = true;

  List<ChatConversationModel> get conversations => _conversations;
  bool get isLoadingConversations => _isLoadingConversations;

  Future<void> fetchConversations() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        _isLoadingConversations = false;
        notifyListeners();
        return;
      }

      final resp = await Supabase.instance.client
          .from('messages')
          .select(
              '*, profiles!messages_sender_id_fkey(name, avatarUrl, isVerified, city, interests, bio), chat_rooms!inner(request_status)')
          .or('sender_id.eq.${session.user.id},recipient_id.eq.${session.user.id}')
          .order('created_at', ascending: false);

      final List<ChatConversationModel> convs = [];
      final Map<String, ChatConversationModel> seen = {};

      for (final row in resp as List) {
        final senderId = row['sender_id'] as String;
        final convId = senderId == session.user.id
            ? row['recipient_id'] as String
            : row['sender_id'] as String;

        if (!seen.containsKey(convId)) {
          final otherUserName = senderId == session.user.id
              ? row['user_profiles'] as Map<String, dynamic>
              : row['user_profiles'] as Map<String, dynamic>;
          final otherAvatar = (row['user_profiles']
              as Map<String, dynamic>)['avatarUrl'] as String?;
          final lastMessage = row['body'] as String?;
          final lastTimestamp = row['created_at'] as String?;
          final unreadCount =
              row['isMe'] == false && row['sender_id'] != session.user.id
                  ? 1
                  : 0;

          final chatRoom = row['chat_rooms'] as Map<String, dynamic>?;
          final requestStatus = chatRoom?['request_status'] as String?;

          final conv = ChatConversationModel(
            id: convId,
            name: otherUserName['name'] as String,
            avatarAsset: otherAvatar ??
                'https://ui-avatars.com/api/?name=${Uri.encodeComponent(otherUserName['name'] as String)}&background=1E1E24&color=FFEC4899',
            city: otherUserName['city'] as String? ?? '',
            age: otherUserName['age'] as int? ?? 0,
            occupation: otherUserName['profession'] as String? ?? '',
            bio: otherUserName['bio'] as String? ?? '',
            interests: otherUserName['interests'] != null
                ? List<String>.from(otherUserName['interests'] as List)
                : [],
            isVerified: otherUserName['isVerified'] as bool? ?? false,
            isOnline: true,
            lastMessage: lastMessage ?? '',
            timestamp: lastTimestamp ?? '',
            unreadCount: unreadCount,
            requestStatus: requestStatus,
            messages: [
              ChatMessageModel(
                id: row['id'] as String,
                senderId: senderId,
                body: lastMessage ?? '',
                timestamp: lastTimestamp ?? '',
                isMe: senderId == session.user.id,
                type: 'text',
              )
            ],
          );
          seen[convId] = conv;
          convs.add(conv);
        }
      }

      _conversations = convs;
      _isLoadingConversations = false;
      notifyListeners();
    } catch (e) {
      _isLoadingConversations = false;
      notifyListeners();
    }
  }

  ChatConversationModel? getConversation(String id) {
    return _conversations.firstWhere((c) => c.id == id,
        orElse: () => throw Exception('Conversation not found'));
  }

  void markAsRead(String conversationId) {
    _conversations = _conversations.map((c) {
      if (c.id == conversationId) {
        return c.copyWith(unreadCount: 0);
      }
      return c;
    }).toList();
    notifyListeners();
  }

  // ── Messaging ──────────────────────────────────────────────────
  void sendMessage(
    String conversationId,
    String text, {
    String type = 'text',
    String? mediaUrl,
  }) {
    if (text.trim().isEmpty && mediaUrl == null) return;

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return;

    final newMsg = ChatMessageModel(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: session.user.id,
      body: text.trim(),
      timestamp: 'Just now',
      isMe: true,
      type: type,
      mediaUrl: mediaUrl,
    );

    try {
      Supabase.instance.client.from('messages').insert({
        'sender_id': session.user.id,
        'recipient_id': conversationId,
        'body': text.trim(),
        'type': type,
        'media_url': mediaUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Continue even if insert fails
    }

    _conversations = _conversations.map((c) {
      if (c.id == conversationId) {
        final updatedMsgs = List<ChatMessageModel>.from(c.messages)
          ..add(newMsg);
        return c.copyWith(
          messages: updatedMsgs,
          lastMessage: type == 'sticker'
              ? 'Sticker sent'
              : (type == 'image'
                  ? 'Photo sent'
                  : (type == 'date_plan'
                      ? 'Date Invitation sent'
                      : text.trim())),
          timestamp: 'Just now',
        );
      }
      return c;
    }).toList();
    notifyListeners();
  }

  void addConversation(ChatConversationModel conversation) {
    _conversations = [..._conversations, conversation];
    notifyListeners();
  }
}
