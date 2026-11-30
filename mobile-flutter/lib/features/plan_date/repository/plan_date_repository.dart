// ─────────────────────────────────────────────────────────────────────────────
// Plan a Date — Repository Interface + Mock Implementation
// ─────────────────────────────────────────────────────────────────────────────
import '../models/plan_date_model.dart';
import '../models/memory_model.dart';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

// ── App Config (coin cost, tile URL) ──────────────────────────────────────────
abstract final class PlanDateConfig {
  /// Coin cost to propose a date. Read from this constant (simulates remote config).
  static const int coinCost = 150;

  /// OSM tile URL template — swap to a production provider for high traffic.
  /// E.g. 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// User-Agent header sent to Nominatim / Photon (required by their TOS).
  static const String nominatimUserAgent = 'YoUnMeApp/3.2 (contact@younme.app)';

  /// Nominatim search endpoint.
  static const String nominatimUrl =
      'https://nominatim.openstreetmap.org/search';
}

// ── Abstract repository ────────────────────────────────────────────────────────
abstract class PlanDateRepository {
  Future<List<DateType>> getDateTypes(DateMode mode);
  Future<PlanDate> proposePlanDate(PlanDate plan);
  Future<Memory> saveMemory(Memory memory);
  Future<String> uploadPhoto(
      String localPath, void Function(double) onProgress);
}

// ── Mock implementation ────────────────────────────────────────────────────────
class SupabasePlanDateRepository implements PlanDateRepository {
  final _supabase = Supabase.instance.client;

  @override
  Future<PlanDate> proposePlanDate(PlanDate plan) async {
    final response = await _supabase
        .from('plan_dates')
        .insert({
          'proposer_id': plan.proposerId,
          'partner_id': plan.partnerId,
          'mode': plan.mode.name,
          'type_id': plan.typeId,
          'start_at': plan.startAt.toIso8601String(),
          'duration_min': plan.durationMin,
          'status': plan.status.name,
        })
        .select()
        .single();

    return plan.copyWith(id: response['id']);
  }

  @override
  Future<String> uploadPhoto(
      String localPath, void Function(double) onProgress) async {
    final file = File(localPath);
    final fileName = 'memory_${DateTime.now().millisecondsSinceEpoch}.jpg';

    // Uploading to Supabase Storage Bucket named 'memories'
    await _supabase.storage.from('memories').upload(fileName, file);

    // Get Public URL
    final publicUrl = _supabase.storage.from('memories').getPublicUrl(fileName);
    return publicUrl;
  }

  @override
  Future<List<DateType>> getDateTypes(DateMode mode) async {
    final response =
        await _supabase.from('date_types').select().eq('mode', mode.name);
    return (response as List).map((json) {
      final map = json as Map<String, dynamic>;
      return DateType(
        id: map['id'] as String,
        label: map['label'] as String,
        emoji: map['emoji'] as String,
        mode: DateMode.values.byName(map['mode'] as String),
      );
    }).toList();
  }

  @override
  Future<Memory> saveMemory(Memory memory) async {
    await _supabase.from('memories').insert({
      'date_id': memory.dateId,
      'rating': memory.rating,
      'tags': memory.tags,
      'photo_paths': memory.photoPaths,
      'note': memory.note,
      'shared_with_partner': memory.sharedWithPartner,
    });

    // Since Memory doesn't have an 'id' field, we just return the passed memory instance
    return memory;
  }
}
