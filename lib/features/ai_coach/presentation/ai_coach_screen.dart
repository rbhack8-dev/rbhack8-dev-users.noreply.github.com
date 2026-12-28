import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/ai_coach_models.dart';
import 'ai_coach_controller.dart';

/// Phase 12: Premium Secure Gemini AI Sleep Coach screen.
///
/// Features:
/// * Clear AI safety & non-medical disclaimer banner
/// * Suggested sleep-related questions
/// * Chat history with guardrail/refusal badges
/// * Typing indicator & error handling
/// * Honest banner if server `GEMINI_API_KEY` is not yet configured
class AiCoachScreen extends ConsumerStatefulWidget {
  const AiCoachScreen({super.key});

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends ConsumerState<AiCoachScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _submit(String text, {required bool isHindi}) async {
    if (text.trim().isEmpty) return;
    _inputCtrl.clear();
    await ref
        .read(aiCoachControllerProvider.notifier)
        .sendMessage(text, isHindi: isHindi);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final isHindi = strings.isHindi;
    final state = ref.watch(aiCoachControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final suggestions = AiSafetyGuardrails.suggestedQuestions(isHindi: isHindi);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.aiCoachTitle),
        actions: [
          if (state.messages.isNotEmpty)
            IconButton(
              tooltip: strings.aiNewChatBtn,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () =>
                  ref.read(aiCoachControllerProvider.notifier).clearChat(),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Safety Notice Banner
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: AppRadius.button,
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      strings.aiSafetyNotice,
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),

            if (!state.isGeminiConfigured)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: AppRadius.button,
                ),
                child: Text(
                  strings.aiServerKeyMissingBanner,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),

            if (state.errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: AppRadius.button,
                ),
                child: Text(
                  state.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
              ),

            // Chat History / Suggested Questions
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.messages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 42,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          strings.aiSuggestedHeading,
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...suggestions.map(
                          (q) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ActionChip(
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(q),
                              ),
                              onPressed: () => _submit(q, isHindi: isHindi),
                            ),
                          ),
                        ),
                        if (!state.isAuthenticated) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            strings.aiSignInPrompt,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount:
                          state.messages.length + (state.isTyping ? 1 : 0),
                      itemBuilder: (_, idx) {
                        if (idx == state.messages.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  strings.aiTypingLabel,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        final msg = state.messages[idx];
                        return _MessageBubble(
                          message: msg,
                          refusalBadge: strings.aiRefusalBadge,
                        );
                      },
                    ),
            ),

            // Input Bar
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) => _submit(val, isHindi: isHindi),
                      decoration: InputDecoration(
                        hintText: strings.aiInputHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filled(
                    tooltip: 'Send',
                    icon: const Icon(Icons.send_rounded),
                    onPressed: state.isTyping
                        ? null
                        : () => _submit(_inputCtrl.text, isHindi: isHindi),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.refusalBadge});

  final AiChatMessage message;
  final String refusalBadge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isUser = message.isUser;
    final isRefusal = !isUser && message.outcome.isRefusal;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser
              ? scheme.primaryContainer
              : isRefusal
              ? scheme.errorContainer.withValues(alpha: 0.6)
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRefusal) ...[
              Text(
                refusalBadge,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message.content,
              style: textTheme.bodyMedium?.copyWith(
                color: isUser
                    ? scheme.onPrimaryContainer
                    : isRefusal
                    ? scheme.onErrorContainer
                    : scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
