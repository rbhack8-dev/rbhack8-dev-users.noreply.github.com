import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_tables.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'ai_coach_models.dart';

/// Contract for NIDRAQUELL's secure server-backed Gemini AI Sleep Coach.
abstract class AiCoachRepository {
  bool get isAuthenticated;

  Future<List<AiChatMessage>> fetchHistory();

  Future<AiCoachReply> sendMessage({
    required String message,
    required String threadId,
    required bool isHindi,
  });

  Future<void> clearHistory();
}

/// Production [AiCoachRepository] invoking the `ai-sleep-coach` Supabase
/// Edge Function. Zero Gemini API keys are stored or referenced in Flutter.
class SupabaseAiCoachRepository implements AiCoachRepository {
  SupabaseAiCoachRepository({this.client});

  final SupabaseClient? client;

  @override
  bool get isAuthenticated =>
      client != null &&
      SupabaseConfig.isConfigured &&
      client!.auth.currentUser != null;

  SupabaseClient _requireClient() {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) {
      throw const SupabaseNotConfiguredException();
    }
    return active;
  }

  String _requireUserId(SupabaseClient active) {
    final userId = active.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Sign in to chat with the AI Sleep Coach.');
    }
    return userId;
  }

  @override
  Future<List<AiChatMessage>> fetchHistory() async {
    final active = client;
    if (active == null || !SupabaseConfig.isConfigured) return const [];
    final user = active.auth.currentUser;
    if (user == null) return const [];

    final rows = await active
        .from(SupabaseTables.aiConversations)
        .select('id, thread_id, role, message_content, metadata, created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: true)
        .limit(60);

    return rows.map(AiChatMessage.fromMap).toList(growable: false);
  }

  @override
  Future<AiCoachReply> sendMessage({
    required String message,
    required String threadId,
    required bool isHindi,
  }) async {
    final active = _requireClient();
    _requireUserId(active);

    // Invoke secure Supabase Edge Function (API key stays strictly on server).
    final response = await active.functions.invoke(
      'ai-sleep-coach',
      body: {
        'message': message,
        'threadId': threadId,
        'locale': isHindi ? 'hi' : 'en',
      },
    );

    final data = response.data;
    if (data is Map) {
      final rawReply = (data['reply'] ?? data['error'] ?? '').toString();
      final outcome = AiGuardrailOutcome.fromDb(data['outcome'] as String?);
      final configured = data['configured'] as bool? ?? true;
      final safeReply = AiSafetyGuardrails.isOutputSafe(rawReply)
          ? rawReply
          : AiSafetyGuardrails.refusalText(
              AiGuardrailOutcome.refusedMedical,
              isHindi: isHindi,
            );
      return AiCoachReply(
        reply: safeReply,
        outcome: AiSafetyGuardrails.isOutputSafe(rawReply)
            ? outcome
            : AiGuardrailOutcome.outputBlocked,
        threadId: (data['threadId'] as String?) ?? threadId,
        isGeminiConfigured: configured,
      );
    }

    throw Exception('Unexpected response from AI Sleep Coach.');
  }

  @override
  Future<void> clearHistory() async {
    final active = _requireClient();
    final userId = _requireUserId(active);

    await active
        .from(SupabaseTables.aiConversations)
        .delete()
        .eq('user_id', userId);
  }
}

final aiCoachRepositoryProvider = Provider<AiCoachRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAiCoachRepository(client: client);
});
