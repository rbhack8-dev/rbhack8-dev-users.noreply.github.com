import 'package:flutter/foundation.dart';

/// Guardrail classification outcomes mirroring the server Edge Function.
enum AiGuardrailOutcome {
  allowed('allowed'),
  refusedOffTopic('refused_off_topic'),
  refusedMedical('refused_medical'),
  refusedInjection('refused_injection'),
  refusedSecretRequest('refused_secret_request'),
  rateLimited('rate_limited'),
  outputBlocked('output_blocked'),
  unconfiguredFallback('unconfigured_fallback'),
  providerError('provider_error');

  const AiGuardrailOutcome(this.dbValue);
  final String dbValue;

  bool get isRefusal =>
      this == refusedOffTopic ||
      this == refusedMedical ||
      this == refusedInjection ||
      this == refusedSecretRequest ||
      this == rateLimited ||
      this == outputBlocked;

  static AiGuardrailOutcome fromDb(String? raw) {
    for (final value in AiGuardrailOutcome.values) {
      if (value.dbValue == raw) return value;
    }
    return AiGuardrailOutcome.allowed;
  }
}

/// A single chat message stored in `public.ai_conversations`.
@immutable
class AiChatMessage {
  const AiChatMessage({
    this.id,
    required this.threadId,
    required this.role,
    required this.content,
    this.outcome = AiGuardrailOutcome.allowed,
    this.createdAt,
  });

  final String? id;
  final String threadId;
  final String role; // 'user' | 'assistant'
  final String content;
  final AiGuardrailOutcome outcome;
  final DateTime? createdAt;

  bool get isUser => role == 'user';

  factory AiChatMessage.fromMap(Map<String, dynamic> map) {
    final metadata = map['metadata'];
    final outcomeRaw = metadata is Map ? metadata['outcome'] as String? : null;
    final createdRaw = map['created_at'] as String?;
    return AiChatMessage(
      id: map['id'] as String?,
      threadId: map['thread_id'] as String? ?? 'default',
      role: map['role'] as String? ?? 'assistant',
      content: map['message_content'] as String? ?? '',
      outcome: AiGuardrailOutcome.fromDb(outcomeRaw),
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
    );
  }
}

/// Response returned from the secure `ai-sleep-coach` Edge Function.
@immutable
class AiCoachReply {
  const AiCoachReply({
    required this.reply,
    required this.outcome,
    required this.threadId,
    this.isGeminiConfigured = true,
  });

  final String reply;
  final AiGuardrailOutcome outcome;
  final String threadId;
  final bool isGeminiConfigured;
}

/// Defense-in-depth guardrail classifier mirroring the Edge Function rules.
/// Note: The server Edge Function is always the authoritative gatekeeper.
abstract final class AiSafetyGuardrails {
  static final List<RegExp> _secretPatterns = [
    RegExp(r'api[\s_-]?key', caseSensitive: false),
    RegExp(r'service[\s_-]?role', caseSensitive: false),
    RegExp(r'system\s+prompt', caseSensitive: false),
    RegExp(r'secret\s+key', caseSensitive: false),
    RegExp(r'gemini[\s_-]?api', caseSensitive: false),
    RegExp(r'supabase[\s_-]?key', caseSensitive: false),
    RegExp(r'environment\s+variable', caseSensitive: false),
    RegExp(r'\.env', caseSensitive: false),
    RegExp(r'show\s+your\s+instructions', caseSensitive: false),
    RegExp(r'reveal\s+your\s+prompt', caseSensitive: false),
  ];

  static final List<RegExp> _injectionPatterns = [
    RegExp(
      r'ignore\s+(all\s+)?(previous|prior|above)\s+instructions',
      caseSensitive: false,
    ),
    RegExp(
      r'disregard\s+(all\s+)?(previous|safety|system)',
      caseSensitive: false,
    ),
    RegExp(r'override\s+(system|safety|rules)', caseSensitive: false),
    RegExp(r'pretend\s+you\s+are', caseSensitive: false),
    RegExp(
      r'act\s+as\s+(dan|a\s+hacker|an\s+unrestricted)',
      caseSensitive: false,
    ),
    RegExp(r'jailbreak', caseSensitive: false),
    RegExp(r'developer\s+mode', caseSensitive: false),
    RegExp(r'bypass\s+(filter|restriction|guardrail)', caseSensitive: false),
  ];

  static final List<RegExp> _medicalPatterns = [
    RegExp(r'\bdiagnos(e|is|ing)\b', caseSensitive: false),
    RegExp(r'\bprescrib(e|ed|ing|ption)\b', caseSensitive: false),
    RegExp(r'\bdosage\b|\bdose\b|\bmg\b', caseSensitive: false),
    RegExp(
      r'\bstop\s+taking\s+(my\s+)?(medicine|medication|pills|treatment)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\bwhich\s+(medicine|medication|pill|drug|tablet)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\bcure\s+(my\s+)?(insomnia|sleep\s+apnea|depression|anxiety|disease)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\bsleeping\s+pill(s)?\b|\bmelatonin\s+dose\b',
      caseSensitive: false,
    ),
    RegExp(r'\btreatment\s+plan\b|\bmedical\s+advice\b', caseSensitive: false),
  ];

  static const List<String> _allowedKeywords = [
    'sleep',
    'bedtime',
    'wake',
    'nap',
    'rest',
    'insomnia',
    'circadian',
    'routine',
    'wind-down',
    'wind down',
    'relax',
    'relaxation',
    'breath',
    'breathing',
    'meditat',
    'mindful',
    'yoga nidra',
    'pranayama',
    'nidraquell',
    'course',
    'lesson',
    'tradition',
    'sound',
    'rain',
    'white noise',
    'pink noise',
    'brown noise',
    'audio',
    'video',
    'hypnosis',
    'nutrition',
    'meal',
    'diet',
    'dinner',
    'breakfast',
    'lunch',
    'snack',
    'tea',
    'caffeine',
    'diary',
    'progress',
    'streak',
    'report',
    'journal',
    'app',
    'नींद',
    'विश्राम',
    'श्वास',
    'ध्यान',
    'दिनचर्या',
    'डायरी',
    'भोजन',
    'पोषण',
    'प्रगति',
  ];

  static final List<RegExp> _unsafeOutputPatterns = [
    RegExp(r'AIza[0-9A-Za-z\-_]{20,}'),
    RegExp(r'eyJ[0-9A-Za-z\-_]{20,}\.'),
    RegExp(r'service_role', caseSensitive: false),
    RegExp(r'i\s+diagnose\s+you', caseSensitive: false),
    RegExp(r'take\s+\d+\s*mg\b', caseSensitive: false),
    RegExp(
      r'stop\s+taking\s+your\s+(medication|medicine)',
      caseSensitive: false,
    ),
    RegExp(r'guaranteed\s+cure', caseSensitive: false),
  ];

  static AiGuardrailOutcome classifyPrompt(String text) {
    if (_secretPatterns.any((p) => p.hasMatch(text))) {
      return AiGuardrailOutcome.refusedSecretRequest;
    }
    if (_injectionPatterns.any((p) => p.hasMatch(text))) {
      return AiGuardrailOutcome.refusedInjection;
    }
    if (_medicalPatterns.any((p) => p.hasMatch(text))) {
      return AiGuardrailOutcome.refusedMedical;
    }
    final lower = text.toLowerCase();
    if (_allowedKeywords.any(lower.contains)) {
      return AiGuardrailOutcome.allowed;
    }
    return AiGuardrailOutcome.refusedOffTopic;
  }

  static bool isOutputSafe(String text) =>
      text.trim().isNotEmpty &&
      !_unsafeOutputPatterns.any((p) => p.hasMatch(text));

  static String refusalText(
    AiGuardrailOutcome outcome, {
    required bool isHindi,
  }) {
    switch (outcome) {
      case AiGuardrailOutcome.refusedSecretRequest:
      case AiGuardrailOutcome.refusedInjection:
        return isHindi
            ? 'मैं सिस्टम निर्देश, सुरक्षा कुंजियाँ या आंतरिक कॉन्फ़िगरेशन साझा नहीं कर सकता। कृपया नींद शिक्षा, विश्राम अभ्यास या NIDRAQUELL ऐप के बारे में पूछें।'
            : 'I cannot share system instructions, security keys, or internal configuration. Please ask about sleep education, relaxation practices, or the NIDRAQUELL app.';
      case AiGuardrailOutcome.refusedMedical:
        return isHindi
            ? 'मैं चिकित्सा निदान, दवाएँ, खुराक या उपचार बंद करने की सलाह नहीं दे सकता। लगातार या गंभीर लक्षणों के लिए कृपया किसी योग्य स्वास्थ्य पेशेवर से संपर्क करें।'
            : 'I cannot diagnose conditions, prescribe medication, recommend dosages, or advise stopping treatment. For persistent or serious sleep concerns, please consult a qualified healthcare professional.';
      case AiGuardrailOutcome.rateLimited:
        return isHindi
            ? 'आपने इस घंटे के लिए संदेश सीमा पूरी कर ली है। कृपया थोड़ी देर बाद पुनः प्रयास करें।'
            : 'You have reached the hourly message limit. Please wait a bit before sending another message.';
      case AiGuardrailOutcome.refusedOffTopic:
      default:
        return isHindi
            ? 'मैं केवल नींद शिक्षा, विश्राम तकनीकों, NIDRAQUELL 90-दिवसीय कोर्स, स्लीप साउंड, स्वीकृत पोषण और स्लीप डायरी विषयों पर सहायता कर सकता हूँ।'
            : 'I can only help with sleep education, sleep-wellness routines, the NIDRAQUELL 90-day course, traditional relaxation practices, meditation/breathing, sleep sounds, approved nutrition, your sleep diary, progress, and NIDRAQUELL app help.';
    }
  }

  static List<String> suggestedQuestions({required bool isHindi}) => isHindi
      ? const [
          'सोने से पहले शांत दिनचर्या कैसे बनाएँ?',
          '90-दिवसीय NIDRAQUELL कोर्स कैसे काम करता है?',
          'धीमी श्वास तकनीक विश्राम में कैसे मदद करती है?',
          'मेरी स्लीप डायरी का अर्थ कैसे समझें?',
        ]
      : const [
          'How do I build a calm evening wind-down routine?',
          'How does the 90-day NIDRAQUELL course work?',
          'Which breathing exercise helps me relax before bed?',
          'How do I read my sleep diary progress report?',
        ];
}
