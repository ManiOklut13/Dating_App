import 'package:flutter/material.dart';
import '../models/discovery_connect_models.dart';

/// Safe image loader that gracefully falls back to a clean placeholder if an asset or URL fails.
class SafeProfileImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const SafeProfileImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF1A1A1A),
      alignment: Alignment.center,
      child: const Icon(Icons.person_outline, color: Color(0xFF8E8E8E), size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget img;
    if (imageUrl.trim().isEmpty) {
      img = _placeholder();
    } else if (imageUrl.startsWith('http')) {
      img = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      final cleanPath = imageUrl.startsWith('/')
          ? 'assets/images$imageUrl'
          : imageUrl;
      img = Image.asset(
        cleanPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: img);
    }
    return img;
  }
}

final ScheduledDateModel kDemoScheduledDate = ScheduledDateModel(
  id: '',
  withUserId: '',
  nickname: '',
  avatar: '',
  venue: '',
  address: '',
  city: '',
  scheduledAt: DateTime(2026),
  durationMins: 0,
  isDate: true,
  activityType: '',
  dressCode: '',
  tableReservation: '',
  romanticMilestone: '',
  sharedPlaylist: '',
  vibeNotes: '',
);

const List<CandidateCard> kDemoProfiles = [];

const List<Map<String, dynamic>> kDiscoveryProfiles = [];

const List<SparkCrushItem> kSparkCrushList = [];

const List<SparkCrushItem> kMegaCrushList = kSparkCrushList;

const List<String> kIcebreakerPrompts = [
  "☕ If we met for coffee, what's your go-to order?",
  "🎵 What's one song that never fails to lift your mood?",
  "✈️ Spontaneous weekend getaway or cozy movie marathon?",
  "🌮 Best street food hidden gem in your city?",
  "🎨 If you could master any skill overnight, what would it be?",
  "📖 What's the last book that genuinely moved you?",
];

List<MatchHistoryItem> generate50Matches() => const [];

final ScheduledDateModel demoScheduledDate = kDemoScheduledDate;
const List<SparkCrushItem> sparkCrushList = kSparkCrushList;
List<LikeHistoryItem> generate50History() => const [];

final List<Map<String, dynamic>> liveProfiles = [];

const List<RandomCallAvatarProfile> randomCallAvatarProfiles = [];

List<LikeHistoryItem> generate50LikesHistory() => const [];
