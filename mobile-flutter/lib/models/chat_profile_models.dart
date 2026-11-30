class ChatMessageModel {
  final String id;
  final String senderId;
  final String body;
  final String timestamp;
  final bool isMe;
  final bool isRead;
  final String type; // 'text', 'image', 'sticker', 'date_plan'
  final String? mediaUrl;
  final bool isPinned;
  final bool isVoiceNote;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.body,
    required this.timestamp,
    required this.isMe,
    this.isRead = true,
    this.type = 'text',
    this.mediaUrl,
    this.isPinned = false,
    this.isVoiceNote = false,
  });
}

class ChatConversationModel {
  final String id;
  final String name;
  final String? avatarAsset;
  final String city;
  final int age;
  final String occupation;
  final String bio;
  final List<String> interests;
  final bool isVerified;
  final bool isOnline;
  final String lastMessage;
  final String timestamp;
  final int unreadCount;
  final bool isPinned;
  final bool isVoiceNote;
  final List<ChatMessageModel> messages;
  final String? requestStatus;

  const ChatConversationModel({
    required this.id,
    required this.name,
    this.avatarAsset,
    required this.city,
    required this.age,
    required this.occupation,
    required this.bio,
    required this.interests,
    this.isVerified = false,
    this.isOnline = false,
    this.isPinned = false,
    this.isVoiceNote = false,
    required this.lastMessage,
    required this.timestamp,
    this.unreadCount = 0,
    required this.messages,
    this.requestStatus,
  });

  ChatConversationModel copyWith({
    int? unreadCount,
    List<ChatMessageModel>? messages,
    String? lastMessage,
    String? timestamp,
  }) {
    return ChatConversationModel(
      id: id,
      name: name,
      avatarAsset: avatarAsset,
      city: city,
      age: age,
      occupation: occupation,
      bio: bio,
      interests: interests,
      isVerified: isVerified,
      isOnline: isOnline,
      lastMessage: lastMessage ?? this.lastMessage,
      timestamp: timestamp ?? this.timestamp,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
    );
  }
}

class UserProfileModel {
  final String id;
  final String name;
  final int age;
  final String city;
  final String bio;
  final String profession;
  final String company;
  final String education;
  final bool isVerified;
  final bool isOnline;
  final int coinBalance;
  final List<String> photos;
  final List<String> interests;
  final Map<String, String> personalPrompt;

  const UserProfileModel({
    required this.id,
    required this.name,
    required this.age,
    required this.city,
    required this.bio,
    required this.profession,
    required this.company,
    required this.education,
    this.isVerified = true,
    this.isOnline = true,
    this.coinBalance = 250,
    required this.photos,
    required this.interests,
    required this.personalPrompt,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(
      id: map['id'] as String,
      name: map['name'] as String,
      age: (map['age'] as num).toInt(),
      city: map['city'] as String,
      bio: map['bio'] as String,
      profession: map['profession'] as String,
      company: map['company'] as String,
      education: map['education'] as String,
      isVerified: map['is_verified'] as bool? ?? true,
      isOnline: map['is_online'] as bool? ?? true,
      coinBalance: (map['coin_balance'] as num?)?.toInt() ?? 250,
      photos:
          (map['photos'] as List<dynamic>?)?.map((e) => e as String).toList() ??
              [],
      interests: (map['interests'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      personalPrompt: (map['personal_prompt'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v as String)) ??
          {'question': '', 'answer': ''},
    );
  }

  UserProfileModel copyWith({
    String? name,
    int? age,
    String? city,
    String? bio,
    String? profession,
    String? company,
    String? education,
    bool? isVerified,
    int? coinBalance,
    List<String>? photos,
    List<String>? interests,
    Map<String, String>? personalPrompt,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      age: age ?? this.age,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      profession: profession ?? this.profession,
      company: company ?? this.company,
      education: education ?? this.education,
      isVerified: isVerified ?? this.isVerified,
      isOnline: isOnline,
      coinBalance: coinBalance ?? this.coinBalance,
      photos: photos ?? this.photos,
      interests: interests ?? this.interests,
      personalPrompt: personalPrompt ?? this.personalPrompt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'city': city,
      'bio': bio,
      'profession': profession,
      'company': company,
      'education': education,
      'is_verified': isVerified,
      'is_online': isOnline,
      'coin_balance': coinBalance,
      'photos': photos,
      'interests': interests,
      'personal_prompt': personalPrompt,
    };
  }
}
