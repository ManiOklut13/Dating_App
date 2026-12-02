import 'package:flutter/material.dart';

import '../data/chat_conversations.dart';
import '../models/chat_profile_models.dart';
import 'api_client.dart';

class AppDataService extends ChangeNotifier {
  static final AppDataService instance = AppDataService._internal();
  AppDataService._internal();

  UserProfileModel _userProfile = const UserProfileModel(
    id: '11111111-1111-1111-1111-111111111111',
    name: 'Alex',
    age: 25,
    city: 'Hyderabad, India',
    bio:
        'Product designer obsessed with minimalist architecture, vintage mechanical keyboards, and finding the best filter coffee in Hyderabad. Always down for spontaneous sunset drives.',
    profession: 'Senior Product Designer',
    company: 'Aura Studio',
    education: 'B.Des in Visual Design, NID',
    isVerified: true,
    isOnline: true,
    coinBalance: 250,
    photos: [
      'assets/images/aditya.jpg',
      'assets/images/ananya.jpg',
      'assets/images/riya.jpg',
      'assets/images/rohit.jpg',
    ],
    interests: ['Music', 'Travel', 'Photography', 'Art', 'Fitness', 'Coffee'],
    personalPrompt: {
      'question': 'The key to my heart is...',
      'answer': 'A curated Spotify indie playlist and secret cafe spots',
    },
  );

  UserProfileModel get userProfile => _userProfile;

  List<ChatConversationModel> _conversations =
      List<ChatConversationModel>.from(mockChatConversations);

  List<ChatConversationModel> get conversations => _conversations;

  List<Map<String, dynamic>> _icebreakers = const [];
  List<Map<String, dynamic>> get icebreakers => _icebreakers;

  String? lastError;

  Future<void> hydrateAllFromBackend() async {
    await Future.wait([
      fetchUserProfile(),
      fetchConversations(),
      fetchIcebreakers(),
    ]);
  }

  Future<void> fetchUserProfile() async {
    try {
      final resp = await ApiClient.instance.getMyProfile();
      final user = (resp['user'] is Map)
          ? Map<String, dynamic>.from(resp['user'] as Map)
          : resp;
      final profile = (resp['profile'] is Map)
          ? Map<String, dynamic>.from(resp['profile'] as Map)
          : (user['profile'] is Map)
              ? Map<String, dynamic>.from(user['profile'] as Map)
              : user;

      int? coins;
      try {
        final walletResp = await ApiClient.instance.getWallet();
        final w = walletResp['wallet'];
        if (w is Map && w['coin_balance'] != null) {
          coins = int.tryParse(w['coin_balance'].toString());
        } else if (walletResp['coin_balance'] != null) {
          coins = int.tryParse(walletResp['coin_balance'].toString());
        }
      } catch (_) {}

      final rawPhotos = resp['photos'] ?? profile['photos'];
      final List<String> parsedPhotos = [];
      if (rawPhotos is List) {
        for (final p in rawPhotos) {
          if (p is Map && p['photo_uri'] != null) {
            parsedPhotos.add(p['photo_uri'].toString());
          } else if (p != null) {
            parsedPhotos.add(p.toString());
          }
        }
      }

      final rawInterests = profile['interests'];
      final List<String> parsedInterests = rawInterests is List
          ? rawInterests.map((e) => e.toString()).toList()
          : _userProfile.interests;

      final firstName = (profile['first_name'] ??
              profile['nickname'] ??
              profile['name'] ??
              _userProfile.name)
          .toString();

      _userProfile = UserProfileModel(
        id: (user['id'] ?? user['uid'] ?? _userProfile.id).toString(),
        name: firstName.isNotEmpty ? firstName : _userProfile.name,
        age: int.tryParse((profile['age'] ?? '').toString()) ??
            _userProfile.age,
        city: (profile['city'] ?? _userProfile.city).toString(),
        bio: (profile['bio'] ?? _userProfile.bio).toString(),
        profession:
            (profile['profession'] ?? profile['job'] ?? _userProfile.profession)
                .toString(),
        company: (profile['company'] ?? _userProfile.company).toString(),
        education:
            (profile['education'] ?? _userProfile.education).toString(),
        isVerified:
            profile['is_verified'] == true || _userProfile.isVerified,
        isOnline: true,
        coinBalance: coins ?? _userProfile.coinBalance,
        photos: parsedPhotos.isNotEmpty ? parsedPhotos : _userProfile.photos,
        interests: parsedInterests,
        personalPrompt: _userProfile.personalPrompt,
      );
      notifyListeners();
    } catch (_) {
      // Keep cached/local profile if offline
    }
  }

  void updateUserProfile(UserProfileModel updated) {
    _userProfile = updated;
    notifyListeners();
    ApiClient.instance.updateProfile({
      'bio': updated.bio,
      'city': updated.city,
      'profession': updated.profession,
      'education': updated.education,
      'interests': updated.interests,
    }).catchError((_) => <String, dynamic>{});
  }

  void toggleInterest(String interest) {
    final currentInterests = List<String>.from(_userProfile.interests);
    if (currentInterests.contains(interest)) {
      currentInterests.remove(interest);
    } else {
      currentInterests.add(interest);
    }
    _userProfile = _userProfile.copyWith(interests: currentInterests);
    notifyListeners();
    ApiClient.instance.updateProfile({
      'interests': currentInterests,
    }).catchError((_) => <String, dynamic>{});
  }

  Future<void> fetchIcebreakers() async {
    try {
      final resp = await ApiClient.instance.getIcebreakers();
      final list = resp['icebreakers'];
      if (list is List) {
        _icebreakers = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> fetchConversations() async {
    try {
      final resp = await ApiClient.instance.getConversations();
      final rawConvs = resp['conversations'];
      if (rawConvs is List && rawConvs.isNotEmpty) {
        final List<ChatConversationModel> loaded = [];
        for (final item in rawConvs) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          final convId = (map['room_id'] ?? map['id'] ?? '').toString();
          if (convId.isEmpty) continue;

          final lastMsgMap = map['last_message'] is Map
              ? Map<String, dynamic>.from(map['last_message'] as Map)
              : null;
          final rawAvatar =
              (map['counterpart_avatar'] ?? '').toString().trim();
          final String? normalizedAvatar = rawAvatar.isEmpty
              ? null
              : rawAvatar.startsWith('/ananya') ||
                      rawAvatar.startsWith('/riya') ||
                      rawAvatar.startsWith('/rohit') ||
                      rawAvatar.startsWith('/aditya')
                  ? 'assets/images$rawAvatar'
                  : rawAvatar;

          List<ChatMessageModel> parsedMessages = [];
          try {
            parsedMessages = await fetchMessagesForConversation(
              convId,
              notify: false,
            );
          } catch (_) {}

          if (parsedMessages.isEmpty && lastMsgMap != null) {
            parsedMessages = [
              ChatMessageModel(
                id: (lastMsgMap['id'] ?? 'msg-1').toString(),
                senderId: (lastMsgMap['sender_id'] ?? '').toString(),
                body: (lastMsgMap['raw_content'] ?? '').toString(),
                timestamp: _formatTimestamp(lastMsgMap['created_at']),
                isMe: lastMsgMap['sender_id']?.toString() == _userProfile.id,
              ),
            ];
          }

          loaded.add(ChatConversationModel(
            id: convId,
            name: (map['counterpart_nickname'] ?? 'Match').toString(),
            avatarAsset: normalizedAvatar ?? 'assets/images/ananya.jpg',
            city: (map['counterpart_city'] ?? 'Mumbai').toString(),
            age: 24,
            occupation: 'YoUnMe Match',
            bio: 'Matched on YoUnMe',
            interests: const ['Coffee', 'Music', 'Travel'],
            isVerified: map['counterpart_is_verified'] == true,
            isOnline: true,
            lastMessage:
                (lastMsgMap?['raw_content'] ?? 'Say hi!').toString(),
            timestamp: _formatTimestamp(lastMsgMap?['created_at']),
            unreadCount: 0,
            messages: parsedMessages,
          ));
        }

        if (loaded.isNotEmpty) {
          // Keep existing mock entries below real conversations only if not duplicated
          final existingIds = loaded.map((c) => c.id).toSet();
          final merged = [
            ...loaded,
            ..._conversations.where((c) => !existingIds.contains(c.id)),
          ];
          _conversations = merged;
          notifyListeners();
        }
      }
    } catch (_) {
      // Keep local mock/cached conversations on offline fallback
    }
  }

  Future<List<ChatMessageModel>> fetchMessagesForConversation(
    String conversationId, {
    bool notify = true,
  }) async {
    try {
      final resp =
          await ApiClient.instance.getConversationMessages(conversationId);
      final rawList = resp['messages'];
      if (rawList is List) {
        final msgs = rawList.whereType<Map>().map((m) {
          final map = Map<String, dynamic>.from(m);
          final senderId = (map['sender_id'] ?? '').toString();
          return ChatMessageModel(
            id: (map['id'] ?? '').toString(),
            senderId: senderId,
            body: (map['raw_content'] ?? '').toString(),
            timestamp: _formatTimestamp(map['created_at']),
            isMe: senderId == _userProfile.id ||
                senderId == '11111111-1111-1111-1111-111111111111' ||
                senderId == 'me',
            type: (map['message_type'] ?? 'text').toString(),
          );
        }).toList();

        // API returns newest first; UI displays oldest->newest
        final chronological = msgs.reversed.toList();
        _conversations = _conversations.map((c) {
          if (c.id == conversationId) {
            return c.copyWith(messages: chronological);
          }
          return c;
        }).toList();
        if (notify) notifyListeners();
        return chronological;
      }
    } catch (_) {}
    return getConversation(conversationId)?.messages ?? [];
  }

  void setConversations(List<ChatConversationModel> conversations) {
    _conversations = List<ChatConversationModel>.from(conversations);
    notifyListeners();
  }

  ChatConversationModel? getConversation(String id) {
    try {
      return _conversations.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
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

  String _mapMessageType(String uiType) {
    switch (uiType) {
      case 'date_plan':
        return 'date_invite';
      case 'text':
      case 'image':
      case 'sticker':
      case 'voice':
      case 'gif':
      case 'gift':
      case 'date_invite':
      case 'call_log':
      case 'memory_card':
        return uiType;
      default:
        return 'text';
    }
  }

  void sendMessage(
    String conversationId,
    String text, {
    String type = 'text',
    String? mediaUrl,
  }) {
    if (text.trim().isEmpty && mediaUrl == null) return;

    final content = text.trim().isNotEmpty ? text.trim() : (mediaUrl ?? '');
    final newMsg = ChatMessageModel(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: _userProfile.id,
      body: content,
      timestamp: 'Just now',
      isMe: true,
      type: type,
      mediaUrl: mediaUrl,
    );

    _conversations = _conversations.map((c) {
      if (c.id == conversationId) {
        final updatedMsgs = List<ChatMessageModel>.from(c.messages)..add(newMsg);
        return c.copyWith(
          messages: updatedMsgs,
          lastMessage: type == 'sticker'
              ? 'Sticker sent'
              : (type == 'image'
                  ? 'Photo sent'
                  : (type == 'date_plan'
                      ? 'Date Invitation sent'
                      : content)),
          timestamp: 'Just now',
        );
      }
      return c;
    }).toList();
    notifyListeners();

    // Persist to NestJS / Supabase backend
    final apiType = _mapMessageType(type);
    ApiClient.instance
        .sendConversationMessage(
          conversationId: conversationId,
          rawContent: content,
          messageType: apiType,
        )
        .catchError((err) {
      lastError = err.toString();
      return <String, dynamic>{};
    });
  }

  String _formatTimestamp(dynamic raw) {
    if (raw == null) return 'Just now';
    final s = raw.toString();
    final dt = DateTime.tryParse(s);
    if (dt == null) return s;
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
