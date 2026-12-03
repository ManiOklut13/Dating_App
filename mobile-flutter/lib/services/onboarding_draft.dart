import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'api_client.dart';
import 'app_data_service.dart';
import 'auth_service.dart';
import 'secure_token_storage.dart';

/// Holds user-entered registration and onboarding inputs across multi-step screens
/// until the onboarding flow submits them to NestJS + Supabase PostgreSQL.
class OnboardingDraft {
  OnboardingDraft._();
  static final OnboardingDraft instance = OnboardingDraft._();

  String email = '';
  String password = '';
  String phone = '';
  String countryCode = '+91';

  String firstName = '';
  String lastName = '';
  DateTime? dob;
  String gender = 'male'; // male | female | non_binary
  String? avatarPath;
  List<String> photos = [];

  List<String> lookingFor = [];
  List<String> sexualOrientations = [];

  int minAge = 18;
  int maxAge = 35;
  int maxDistanceKm = 50;
  List<String> interests = [];

  String city = '';
  String profession = '';
  String education = '';
  String bio = '';

  bool isFaceVerified = false;
  bool isVoiceVerified = false;
  bool pushNotificationsEnabled = true;
  bool contactsSynced = false;
  String whoCanMessage = 'matches'; // everyone | matches | nobody

  String get fullName =>
      [firstName.trim(), lastName.trim()].where((e) => e.isNotEmpty).join(' ');

  String get dobIso {
    final d = dob;
    if (d == null) return '2000-01-01';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String get backendGender {
    final g = gender.trim().toLowerCase();
    if (g == 'woman' || g == 'female') return 'female';
    if (g == 'non-binary' || g == 'non_binary') return 'non_binary';
    if (g == 'other') return 'other';
    return 'male';
  }

  void setFullName(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) {
      firstName = '';
      lastName = '';
      return;
    }
    firstName = parts.first;
    lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
  }

  /// Ensures authentication session exists if credentials are in the draft,
  /// uploads real local photos to Supabase Storage, saves all demographics and
  /// preferences to PostgreSQL, and refreshes [AppDataService].
  Future<void> submitToBackend() async {
    final hasSession = await SecureTokenStorage.instance.hasSession();
    if (!hasSession && email.trim().isNotEmpty && password.length >= 6) {
      final signInRes = await AuthService.instance.signIn(
        email: email.trim(),
        password: password,
      );
      if (!signInRes.success) {
        await AuthService.instance.signUp(
          email: email.trim(),
          password: password,
          phone: phone.trim().isNotEmpty ? phone.trim() : null,
          firstName: firstName.trim().isNotEmpty ? firstName.trim() : null,
          lastName: lastName.trim().isNotEmpty ? lastName.trim() : null,
        );
      }
    }

    final displayName =
        firstName.trim().isNotEmpty ? firstName.trim() : fullName;

    // Upload real device photo files if picked from camera/gallery
    if (!kIsWeb) {
      final candidatePaths = <String>[
        if (avatarPath != null &&
            avatarPath!.isNotEmpty &&
            !avatarPath!.startsWith('http') &&
            !avatarPath!.startsWith('assets/'))
          avatarPath!,
        ...photos.where((p) =>
            p.isNotEmpty && !p.startsWith('http') && !p.startsWith('assets/')),
      ];
      final localFiles = candidatePaths
          .map((p) => File(p))
          .where((f) => f.existsSync())
          .toList();
      if (localFiles.length >= 2) {
        try {
          await ApiClient.instance.uploadPhotos(localFiles);
        } catch (_) {}
      }
    }

    final orientationsLower = sexualOrientations
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    final remoteUrls = [
      if (avatarPath != null && avatarPath!.startsWith('http')) avatarPath!,
      ...photos.where((p) => p.startsWith('http')),
    ];

    try {
      await AuthService.instance.saveDemographics({
        if (displayName.isNotEmpty) 'nickname': displayName,
        if (fullName.isNotEmpty) 'first_name': fullName,
        'date_of_birth': dobIso,
        'gender': backendGender,
        'sexual_orientations':
            orientationsLower.isNotEmpty ? orientationsLower : ['straight'],
        'interests': interests,
      });
    } catch (_) {}

    try {
      await AuthService.instance.saveOnboardingWizard({
        if (firstName.trim().isNotEmpty) 'first_name': firstName.trim(),
        if (lastName.trim().isNotEmpty) 'last_name': lastName.trim(),
        if (displayName.isNotEmpty) 'nickname': displayName,
        'dob': dobIso,
        'gender': backendGender,
        if (bio.trim().isNotEmpty) 'bio': bio.trim(),
        if (city.trim().isNotEmpty) 'city': city.trim(),
        if (profession.trim().isNotEmpty) 'profession': profession.trim(),
        if (education.trim().isNotEmpty) 'education': education.trim(),
        if (interests.isNotEmpty) 'interests': interests,
        if (lookingFor.isNotEmpty) 'looking_for': lookingFor,
        if (orientationsLower.isNotEmpty)
          'sexual_orientations': orientationsLower,
        'min_age': minAge,
        'max_age': maxAge,
        'max_distance_km': maxDistanceKm,
        'who_can_message': whoCanMessage,
        'push_notifications_enabled': pushNotificationsEnabled,
        'liveness_verified': isFaceVerified,
        'is_voice_verified': isVoiceVerified,
        if (remoteUrls.isNotEmpty) 'photo_urls': remoteUrls,
        'complete_onboarding': true,
      });
    } catch (_) {}

    try {
      await ApiClient.instance.verifyBiometrics(
        isVoiceVerified: isVoiceVerified,
        isFaceVerified: isFaceVerified,
      );
    } catch (_) {}

    await AppDataService.instance.hydrateAllFromBackend();
  }

  void clear() {
    email = '';
    password = '';
    phone = '';
    countryCode = '+91';
    firstName = '';
    lastName = '';
    dob = null;
    gender = 'male';
    avatarPath = null;
    photos = [];
    lookingFor = [];
    sexualOrientations = [];
    minAge = 18;
    maxAge = 35;
    maxDistanceKm = 50;
    interests = [];
    city = '';
    profession = '';
    education = '';
    bio = '';
    isFaceVerified = false;
    isVoiceVerified = false;
    pushNotificationsEnabled = true;
    contactsSynced = false;
    whoCanMessage = 'matches';
  }
}
