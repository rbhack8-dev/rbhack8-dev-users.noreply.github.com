import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';

/// Public published tradition summary returned from `public.traditions`.
class TraditionSummary {
  const TraditionSummary({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    this.isSample = false,
  });

  final String id;
  final String slug;
  final String name;
  final String description;
  final bool isSample;

  factory TraditionSummary.fromMap(Map<String, dynamic> map) {
    return TraditionSummary(
      id: map['id'] as String,
      slug: map['slug'] as String,
      name: map['name'] as String,
      description: (map['description'] as String?) ?? '',
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

/// Public published therapy day summary returned from `public.therapy_days`.
class TherapyDaySummary {
  const TherapyDaySummary({
    required this.id,
    required this.dayNumber,
    required this.title,
    required this.titleHi,
    required this.summary,
    this.isSample = false,
  });

  final String id;
  final int dayNumber;
  final String title;
  final String titleHi;
  final String summary;
  final bool isSample;

  factory TherapyDaySummary.fromMap(Map<String, dynamic> map) {
    return TherapyDaySummary(
      id: map['id'] as String,
      dayNumber: map['day_number'] as int,
      title: map['title'] as String,
      titleHi: (map['title_hi'] as String?) ?? '',
      summary: (map['summary'] as String?) ?? '',
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

/// Contract for read-only access to published educational content.
abstract class ContentRepository {
  Future<List<TraditionSummary>> fetchPublishedTraditions();
  Future<List<TherapyDaySummary>> fetchPublishedTherapyDays();
}

/// Production [ContentRepository] querying RLS-protected public tables.
class SupabaseContentRepository implements ContentRepository {
  SupabaseContentRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  @override
  Future<List<TraditionSummary>> fetchPublishedTraditions() async {
    final active = _requireClient();
    final rows = await active
        .from(SupabaseTables.traditions)
        .select('id, slug, name, description, is_sample')
        .eq('is_published', true)
        .order('sort_order', ascending: true);
    return rows.map(TraditionSummary.fromMap).toList(growable: false);
  }

  @override
  Future<List<TherapyDaySummary>> fetchPublishedTherapyDays() async {
    final active = _requireClient();
    final rows = await active
        .from(SupabaseTables.therapyDays)
        .select('id, day_number, title, title_hi, summary, is_sample')
        .eq('is_published', true)
        .order('day_number', ascending: true);
    return rows.map(TherapyDaySummary.fromMap).toList(growable: false);
  }
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseContentRepository(client: client);
});
