import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_profile_models.dart';
import 'api_client.dart';

class AppDataService extends ChangeNotifier {
  static final AppDataService instance = AppDataService._internal();
  AppDataService._internal();

  static const UserProfileModel _emptyProfile = UserProfileModel(
    id: '',
    name: '',
    age: 18,
    city: '',
    bio: '',
    profession: '',
    company: '',
    education: '',
    isVerified: false,
    isOnline: true,
    coinBalance: 0,
    photos: [],
    interests: [],
    personalPrompt: {},
  );

  UserProfileModel _userProfile = _emptyProfile;

  UserProfileModel get userProfile => _userProfile;

  List<ChatConversationModel> _conversations = [];

  List<ChatConversationModel> get conversations => _conversations;

  List<Map<String, dynamic>> _icebreakers = const [];
  List<Map<String, dynamic>> get icebreakers => _icebreakers;

  String? lastError;

  void reset() {
    _userProfile = _emptyProfile;
    _conversations = [];
    _icebreakers = const [];
    lastError = null;
    notifyListeners();
  }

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
        if (walletResp['balance'] != null) {
          coins = int.tryParse(walletResp['balance'].toString());
        } else if (w is Map && w['coin_balance'] != null) {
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

      String resolvedName = (profile['first_name'] ??
              profile['nickname'] ??
              profile['name'] ??
              user['first_name'] ??
              user['nickname'] ??
              '')
          .toString()
          .trim();

      if (resolvedName.isEmpty || resolvedName == 'User' || resolvedName == 'Member') {
        try {
          final meta = Supabase.instance.client.auth.currentUser?.userMetadata;
          final metaName = (meta?['first_name'] ??
                  meta?['full_name'] ??
                  meta?['name'] ??
                  '')
              .toString()
              .trim();
          if (metaName.isNotEmpty) {
            resolvedName = metaName;
          }
        } catch (_) {}
      }

      if (resolvedName.isEmpty && user['email'] != null) {
        resolvedName = user['email'].toString().split('@').first;
      }

      int parsedAge = int.tryParse((profile['age'] ?? '').toString()) ?? 0;
      if (parsedAge <= 0 && profile['date_of_birth'] != null) {
        final dob = DateTime.tryParse(profile['date_of_birth'].toString());
        if (dob != null) {
          final now = DateTime.now();
          parsedAge = now.year - dob.year;
          if (now.month < dob.month ||
              (now.month == dob.month && now.day < dob.day)) {
            parsedAge--;
          }
        }
      }

      _userProfile = UserProfileModel(
        id: (user['id'] ?? user['uid'] ?? _userProfile.id).toString(),
        name: resolvedName.isNotEmpty ? resolvedName : _userProfile.name,
        age: parsedAge > 0 ? parsedAge : _userProfile.age,
        city: (profile['city'] ?? _userProfile.city).toString(),
        bio: (profile['bio'] ?? _userProfile.bio).toString(),
        profession:
            (profile['profession'] ?? profile['job'] ?? _userProfile.profession)
                .toString(),
        company: (profile['company'] ?? _userProfile.company).toString(),
        education:
            (profile['education'] ?? _userProfile.education).toString(),
        isVerified: profile['is_verified'] == true,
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
      if (updated.name.trim().isNotEmpty) 'first_name': updated.name.trim(),
      if (updated.name.trim().isNotEmpty) 'nickname': updated.name.trim(),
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
      if (rawConvs is List) {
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
          final String? normalizedAvatar = rawAvatar.isEmpty ? null : rawAvatar;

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
            name: (map['counterpart_nickname'] ?? 'Member').toString(),
            avatarAsset: normalizedAvatar,
            city: (map['counterpart_city'] ?? '').toString(),
            age: int.tryParse((map['counterpart_age'] ?? '').toString()) ?? 24,
            occupation: (map['counterpart_profession'] ?? 'YoUnMe Match').toString(),
            bio: (map['counterpart_bio'] ?? '').toString(),
            interests: const [],
            isVerified: map['counterpart_is_verified'] == true,
            isOnline: true,
            lastMessage:
                (lastMsgMap?['raw_content'] ?? 'Matched! Say hello').toString(),
            timestamp: _formatTimestamp(lastMsgMap?['created_at']),
            unreadCount: 0,
            messages: parsedMessages,
          ));
        }

        _conversations = loaded;
        notifyListeners();
      }
    } catch (err) {
      lastError = err.toString();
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
            isMe: senderId == _userProfile.id || senderId == 'me',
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

  Future<bool> sendMessage(
    String conversationId,
    String text, {
    String type = 'text',
    String? mediaUrl,
  }) async {
    if (text.trim().isEmpty && mediaUrl == null) return false;

    final content = text.trim().isNotEmpty ? text.trim() : (mediaUrl ?? '');
    final tempId = 'msg-${DateTime.now().millisecondsSinceEpoch}';
    final newMsg = ChatMessageModel(
      id: tempId,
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
    try {
      final res = await ApiClient.instance.sendConversationMessage(
        conversationId: conversationId,
        rawContent: content,
        messageType: apiType,
      );
      if (res['success'] == true) {
        lastError = null;
        final serverMsg = res['message'];
        if (serverMsg is Map && serverMsg['id'] != null) {
          final realId = serverMsg['id'].toString();
          _conversations = _conversations.map((c) {
            if (c.id != conversationId) return c;
            final updatedMsgs = c.messages
                .map((m) => m.id == tempId
                    ? ChatMessageModel(
                        id: realId,
                        senderId: m.senderId,
                        body: m.body,
                        timestamp: m.timestamp,
                        isMe: m.isMe,
                        type: m.type,
                        mediaUrl: m.mediaUrl,
                      )
                    : m)
                .toList();
            return c.copyWith(messages: updatedMsgs);
          }).toList();
          notifyListeners();
        }
        return true;
      }
      lastError = res['message']?.toString() ??
          res['error']?.toString() ??
          'Message failed to save.';
    } catch (err) {
      lastError = err.toString();
    }

    // Roll back unsaved optimistic bubble on transmission failure
    _conversations = _conversations.map((c) {
      if (c.id != conversationId) return c;
      final remaining = c.messages.where((m) => m.id != tempId).toList();
      return c.copyWith(messages: remaining);
    }).toList();
    notifyListeners();
    return false;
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
