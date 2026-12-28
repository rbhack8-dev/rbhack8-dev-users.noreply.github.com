import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ai_coach_models.dart';
import '../data/ai_coach_repository.dart';

@immutable
class AiCoachState {
  const AiCoachState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.isTyping = false,
    this.isGeminiConfigured = true,
    this.errorMessage,
    this.threadId = 'default-thread',
    this.messages = const [],
  });

  final bool isAuthenticated;
  final bool isLoading;
  final bool isTyping;
  final bool isGeminiConfigured;
  final String? errorMessage;
  final String threadId;
  final List<AiChatMessage> messages;

  AiCoachState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    bool? isTyping,
    bool? isGeminiConfigured,
    String? errorMessage,
    bool clearError = false,
    String? threadId,
    List<AiChatMessage>? messages,
  }) {
    return AiCoachState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      isTyping: isTyping ?? this.isTyping,
      isGeminiConfigured: isGeminiConfigured ?? this.isGeminiConfigured,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      threadId: threadId ?? this.threadId,
      messages: messages ?? this.messages,
    );
  }
}

final aiCoachControllerProvider =
    NotifierProvider<AiCoachController, AiCoachState>(AiCoachController.new);

class AiCoachController extends Notifier<AiCoachState> {
  @override
  AiCoachState build() {
    final repo = ref.watch(aiCoachRepositoryProvider);
    Future.microtask(_loadHistory);
    return AiCoachState(
      isAuthenticated: repo.isAuthenticated,
      isLoading: repo.isAuthenticated,
    );
  }

  Future<void> _loadHistory() async {
    final repo = ref.read(aiCoachRepositoryProvider);
    if (!repo.isAuthenticated) {
      state = state.copyWith(isAuthenticated: false, isLoading: false);
      return;
    }
    try {
      final history = await repo.fetchHistory();
      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        messages: history,
        threadId: history.isNotEmpty ? history.last.threadId : state.threadId,
      );
    } catch (_) {
      state = state.copyWith(isAuthenticated: true, isLoading: false);
    }
  }

  Future<void> sendMessage(String rawText, {required bool isHindi}) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isTyping) return;

    final repo = ref.read(aiCoachRepositoryProvider);
    final userMsg = AiChatMessage(
      threadId: state.threadId,
      role: 'user',
      content: text,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      clearError: true,
    );

    if (!repo.isAuthenticated) {
      final outcome = AiSafetyGuardrails.classifyPrompt(text);
      final replyText = outcome.isRefusal
          ? AiSafetyGuardrails.refusalText(outcome, isHindi: isHindi)
          : (isHindi
                ? 'सुरक्षित Gemini AI स्लीप कोच से जुड़ने के लिए कृपया साइन इन करें।'
                : 'Please sign in to send sleep questions to the secure Gemini AI Sleep Coach.');
      state = state.copyWith(
        isTyping: false,
        messages: [
          ...state.messages,
          AiChatMessage(
            threadId: state.threadId,
            role: 'assistant',
            content: replyText,
            outcome: outcome,
            createdAt: DateTime.now(),
          ),
        ],
      );
      return;
    }

    try {
      final reply = await repo.sendMessage(
        message: text,
        threadId: state.threadId,
        isHindi: isHindi,
      );
      state = state.copyWith(
        isTyping: false,
        isGeminiConfigured: reply.isGeminiConfigured,
        threadId: reply.threadId,
        messages: [
          ...state.messages,
          AiChatMessage(
            threadId: reply.threadId,
            role: 'assistant',
            content: reply.reply,
            outcome: reply.outcome,
            createdAt: DateTime.now(),
          ),
        ],
      );
    } catch (_) {
      state = state.copyWith(
        isTyping: false,
        errorMessage: isHindi
            ? 'संदेश भेजा नहीं जा सका। कृपया पुनः प्रयास करें।'
            : 'Could not reach the AI Sleep Coach service. Please try again.',
      );
    }
  }

  Future<void> clearChat() async {
    final repo = ref.read(aiCoachRepositoryProvider);
    state = state.copyWith(messages: const [], clearError: true);
    if (repo.isAuthenticated) {
      try {
        await repo.clearHistory();
      } catch (_) {
        // Keep local clear non-destructive for UX.
      }
    }
  }
}
