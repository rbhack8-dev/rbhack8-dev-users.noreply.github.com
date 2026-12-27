import '../../course/data/course_models.dart';

/// User save type backed by `public.user_saved_items`.
enum UserSavedKind {
  favourite('favourite'),
  bookmark('bookmark');

  const UserSavedKind(this.dbValue);
  final String dbValue;
}

class SavedItemState {
  const SavedItemState({
    this.isFavourite = false,
    this.isBookmarked = false,
    this.resumePositionSeconds = 0,
  });

  final bool isFavourite;
  final bool isBookmarked;
  final int resumePositionSeconds;

  SavedItemState copyWith({
    bool? isFavourite,
    bool? isBookmarked,
    int? resumePositionSeconds,
  }) {
    return SavedItemState(
      isFavourite: isFavourite ?? this.isFavourite,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      resumePositionSeconds:
          resumePositionSeconds ?? this.resumePositionSeconds,
    );
  }
}

class RelatedMediaItem {
  const RelatedMediaItem({
    required this.id,
    required this.title,
    required this.titleHi,
    this.durationSeconds,
    this.isSample = false,
  });

  final String id;
  final String title;
  final String titleHi;
  final int? durationSeconds;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;
}

class TechniqueTranslation {
  const TechniqueTranslation({
    required this.locale,
    required this.title,
    this.summary = '',
    this.instructions = '',
    this.benefits = '',
    this.precautions = '',
    this.historicalBackground = '',
    this.traditionalPurpose = '',
    this.modernInterpretation = '',
    this.contraindications = '',
    this.beginnerModifications = '',
    this.steps = const [],
  });

  final String locale;
  final String title;
  final String summary;
  final String instructions;
  final String benefits;
  final String precautions;
  final String historicalBackground;
  final String traditionalPurpose;
  final String modernInterpretation;
  final String contraindications;
  final String beginnerModifications;
  final List<String> steps;

  factory TechniqueTranslation.fromMap(Map<String, dynamic> map) {
    final rawSteps = map['steps'];
    final parsedSteps = rawSteps is List
        ? rawSteps.whereType<String>().toList(growable: false)
        : const <String>[];
    return TechniqueTranslation(
      locale: (map['locale'] as String?) ?? 'en',
      title: (map['title'] as String?) ?? '',
      summary: (map['summary'] as String?) ?? '',
      instructions: (map['instructions'] as String?) ?? '',
      benefits: (map['benefits'] as String?) ?? '',
      precautions: (map['precautions'] as String?) ?? '',
      historicalBackground: (map['historical_background'] as String?) ?? '',
      traditionalPurpose: (map['traditional_purpose'] as String?) ?? '',
      modernInterpretation: (map['modern_interpretation'] as String?) ?? '',
      contraindications: (map['contraindications'] as String?) ?? '',
      beginnerModifications: (map['beginner_modifications'] as String?) ?? '',
      steps: parsedSteps,
    );
  }
}

/// Complete backend-driven detail payload for a traditional technique.
class TechniqueDetail {
  const TechniqueDetail({
    required this.id,
    required this.slug,
    required this.category,
    required this.difficulty,
    this.originalName,
    this.culturalOrigin = '',
    this.durationMinutes,
    this.evidenceGrade,
    this.english,
    this.hindi,
    this.references = const [],
    this.relatedAudio = const [],
    this.relatedVideos = const [],
    this.isSample = false,
    this.isAuthenticated = false,
  });

  final String id;
  final String slug;
  final String category;
  final String difficulty;
  final String? originalName;
  final String culturalOrigin;
  final int? durationMinutes;
  final EvidenceGrade? evidenceGrade;
  final TechniqueTranslation? english;
  final TechniqueTranslation? hindi;
  final List<CourseEvidenceSource> references;
  final List<RelatedMediaItem> relatedAudio;
  final List<RelatedMediaItem> relatedVideos;
  final bool isSample;
  final bool isAuthenticated;

  TechniqueTranslation? preferred(bool isHindi) =>
      isHindi ? (hindi ?? english) : (english ?? hindi);
}
