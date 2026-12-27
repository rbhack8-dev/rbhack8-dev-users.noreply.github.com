/// Evidence grades displayed transparently on traditions, days, and lessons.
enum EvidenceGrade {
  a('A', 'Strong evidence', 'मज़बूत प्रमाण'),
  b('B', 'Moderate evidence', 'मध्यम प्रमाण'),
  c('C', 'Preliminary evidence', 'प्रारंभिक प्रमाण'),
  d('D', 'Traditional / emerging', 'पारंपरिक / उभरता हुआ');

  const EvidenceGrade(this.code, this.labelEn, this.labelHi);

  final String code;
  final String labelEn;
  final String labelHi;

  String label(bool isHindi) => isHindi ? labelHi : labelEn;

  static EvidenceGrade? tryParse(String? raw) {
    if (raw == null) return null;
    switch (raw.toUpperCase()) {
      case 'A':
        return EvidenceGrade.a;
      case 'B':
        return EvidenceGrade.b;
      case 'C':
        return EvidenceGrade.c;
      case 'D':
        return EvidenceGrade.d;
      default:
        return null;
    }
  }
}

/// Lock/completion state of a daily lesson in the sequential progression.
enum LessonAccessState { locked, unlocked, completed }

class CourseTradition {
  const CourseTradition({
    required this.id,
    required this.slug,
    required this.name,
    required this.nameHi,
    required this.description,
    required this.descriptionHi,
    required this.sortOrder,
    this.dayRangeStart,
    this.dayRangeEnd,
    this.culturalHistoryEn = '',
    this.culturalHistoryHi = '',
    this.modernAdaptationEn = '',
    this.modernAdaptationHi = '',
    this.safetyNotesEn = '',
    this.safetyNotesHi = '',
    this.evidenceGrade,
    this.isSample = false,
  });

  final String id;
  final String slug;
  final String name;
  final String nameHi;
  final String description;
  final String descriptionHi;
  final int sortOrder;
  final int? dayRangeStart;
  final int? dayRangeEnd;
  final String culturalHistoryEn;
  final String culturalHistoryHi;
  final String modernAdaptationEn;
  final String modernAdaptationHi;
  final String safetyNotesEn;
  final String safetyNotesHi;
  final EvidenceGrade? evidenceGrade;
  final bool isSample;

  String localizedName(bool isHindi) =>
      isHindi && nameHi.isNotEmpty ? nameHi : name;

  String localizedDescription(bool isHindi) =>
      isHindi && descriptionHi.isNotEmpty ? descriptionHi : description;

  String localizedCulturalHistory(bool isHindi) =>
      isHindi && culturalHistoryHi.isNotEmpty
      ? culturalHistoryHi
      : culturalHistoryEn;

  String localizedModernAdaptation(bool isHindi) =>
      isHindi && modernAdaptationHi.isNotEmpty
      ? modernAdaptationHi
      : modernAdaptationEn;

  String localizedSafetyNotes(bool isHindi) =>
      isHindi && safetyNotesHi.isNotEmpty ? safetyNotesHi : safetyNotesEn;

  factory CourseTradition.fromMap(Map<String, dynamic> map) {
    return CourseTradition(
      id: map['id'] as String,
      slug: map['slug'] as String,
      name: (map['name'] as String?) ?? '',
      nameHi: (map['name_hi'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      descriptionHi: (map['description_hi'] as String?) ?? '',
      sortOrder: (map['sort_order'] as int?) ?? 0,
      dayRangeStart: map['day_range_start'] as int?,
      dayRangeEnd: map['day_range_end'] as int?,
      culturalHistoryEn: (map['cultural_history_en'] as String?) ?? '',
      culturalHistoryHi: (map['cultural_history_hi'] as String?) ?? '',
      modernAdaptationEn: (map['modern_adaptation_en'] as String?) ?? '',
      modernAdaptationHi: (map['modern_adaptation_hi'] as String?) ?? '',
      safetyNotesEn: (map['safety_notes_en'] as String?) ?? '',
      safetyNotesHi: (map['safety_notes_hi'] as String?) ?? '',
      evidenceGrade: EvidenceGrade.tryParse(map['evidence_grade'] as String?),
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

class CourseDay {
  const CourseDay({
    required this.id,
    required this.dayNumber,
    required this.title,
    required this.titleHi,
    required this.summary,
    required this.summaryHi,
    this.traditionId,
    this.evidenceGrade,
    this.isSample = false,
  });

  final String id;
  final int dayNumber;
  final String title;
  final String titleHi;
  final String summary;
  final String summaryHi;
  final String? traditionId;
  final EvidenceGrade? evidenceGrade;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  String localizedSummary(bool isHindi) =>
      isHindi && summaryHi.isNotEmpty ? summaryHi : summary;

  factory CourseDay.fromMap(Map<String, dynamic> map) {
    return CourseDay(
      id: map['id'] as String,
      dayNumber: map['day_number'] as int,
      title: (map['title'] as String?) ?? '',
      titleHi: (map['title_hi'] as String?) ?? '',
      summary: (map['summary'] as String?) ?? '',
      summaryHi: (map['summary_hi'] as String?) ?? '',
      traditionId: map['tradition_id'] as String?,
      evidenceGrade: EvidenceGrade.tryParse(map['evidence_grade'] as String?),
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

class CourseLesson {
  const CourseLesson({
    required this.id,
    required this.therapyDayId,
    required this.title,
    required this.titleHi,
    required this.content,
    required this.contentHi,
    required this.lessonOrder,
    this.techniqueId,
    this.durationMinutes,
    this.culturalHistoryEn = '',
    this.culturalHistoryHi = '',
    this.modernAdaptationEn = '',
    this.modernAdaptationHi = '',
    this.safetyNotesEn = '',
    this.safetyNotesHi = '',
    this.referenceNotes = '',
    this.evidenceGrade,
    this.isPremium = false,
    this.isSample = false,
  });

  final String id;
  final String therapyDayId;
  final String? techniqueId;
  final String title;
  final String titleHi;
  final String content;
  final String contentHi;
  final int lessonOrder;
  final int? durationMinutes;
  final String culturalHistoryEn;
  final String culturalHistoryHi;
  final String modernAdaptationEn;
  final String modernAdaptationHi;
  final String safetyNotesEn;
  final String safetyNotesHi;
  final String referenceNotes;
  final EvidenceGrade? evidenceGrade;
  final bool isPremium;
  final bool isSample;

  String localizedTitle(bool isHindi) =>
      isHindi && titleHi.isNotEmpty ? titleHi : title;

  String localizedContent(bool isHindi) =>
      isHindi && contentHi.isNotEmpty ? contentHi : content;

  String localizedCulturalHistory(bool isHindi) =>
      isHindi && culturalHistoryHi.isNotEmpty
      ? culturalHistoryHi
      : culturalHistoryEn;

  String localizedModernAdaptation(bool isHindi) =>
      isHindi && modernAdaptationHi.isNotEmpty
      ? modernAdaptationHi
      : modernAdaptationEn;

  String localizedSafetyNotes(bool isHindi) =>
      isHindi && safetyNotesHi.isNotEmpty ? safetyNotesHi : safetyNotesEn;

  factory CourseLesson.fromMap(Map<String, dynamic> map) {
    return CourseLesson(
      id: map['id'] as String,
      therapyDayId: map['therapy_day_id'] as String,
      techniqueId: map['technique_id'] as String?,
      title: (map['title'] as String?) ?? '',
      titleHi: (map['title_hi'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      contentHi: (map['content_hi'] as String?) ?? '',
      lessonOrder: (map['lesson_order'] as int?) ?? 0,
      durationMinutes: map['duration_minutes'] as int?,
      culturalHistoryEn: (map['cultural_history_en'] as String?) ?? '',
      culturalHistoryHi: (map['cultural_history_hi'] as String?) ?? '',
      modernAdaptationEn: (map['modern_adaptation_en'] as String?) ?? '',
      modernAdaptationHi: (map['modern_adaptation_hi'] as String?) ?? '',
      safetyNotesEn: (map['safety_notes_en'] as String?) ?? '',
      safetyNotesHi: (map['safety_notes_hi'] as String?) ?? '',
      referenceNotes: (map['reference_notes'] as String?) ?? '',
      evidenceGrade: EvidenceGrade.tryParse(map['evidence_grade'] as String?),
      isPremium: (map['is_premium'] as bool?) ?? false,
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

class CourseEvidenceSource {
  const CourseEvidenceSource({
    required this.id,
    required this.title,
    this.techniqueId,
    this.authors,
    this.publication,
    this.publicationYear,
    this.sourceUrl,
    this.summary = '',
    this.evidenceGrade,
    this.isSample = false,
  });

  final String id;
  final String? techniqueId;
  final String title;
  final String? authors;
  final String? publication;
  final int? publicationYear;
  final String? sourceUrl;
  final String summary;
  final EvidenceGrade? evidenceGrade;
  final bool isSample;

  factory CourseEvidenceSource.fromMap(Map<String, dynamic> map) {
    return CourseEvidenceSource(
      id: map['id'] as String,
      techniqueId: map['technique_id'] as String?,
      title: (map['title'] as String?) ?? '',
      authors: map['authors'] as String?,
      publication: map['publication'] as String?,
      publicationYear: map['publication_year'] as int?,
      sourceUrl: map['source_url'] as String?,
      summary: (map['summary'] as String?) ?? '',
      evidenceGrade: EvidenceGrade.tryParse(map['evidence_grade'] as String?),
      isSample: (map['is_sample'] as bool?) ?? false,
    );
  }
}

/// Aggregated 90-day course overview with computed sequential lock/unlock
/// progression rules.
class CourseOverviewData {
  const CourseOverviewData({
    this.isConfigured = true,
    this.isAuthenticated = false,
    this.traditions = const [],
    this.days = const [],
    this.lessons = const [],
    this.evidenceSources = const [],
    this.completedLessonIds = const {},
  });

  final bool isConfigured;
  final bool isAuthenticated;
  final List<CourseTradition> traditions;
  final List<CourseDay> days;
  final List<CourseLesson> lessons;
  final List<CourseEvidenceSource> evidenceSources;
  final Set<String> completedLessonIds;

  /// Lessons ordered chronologically by their parent day number, then `lessonOrder`.
  List<CourseLesson> get orderedLessons {
    final dayNumberById = {for (final d in days) d.id: d.dayNumber};
    final copy = List<CourseLesson>.from(lessons);
    copy.sort((a, b) {
      final da = dayNumberById[a.therapyDayId] ?? 9999;
      final db = dayNumberById[b.therapyDayId] ?? 9999;
      final byDay = da.compareTo(db);
      if (byDay != 0) return byDay;
      return a.lessonOrder.compareTo(b.lessonOrder);
    });
    return copy;
  }

  /// Determines sequential access state for a lesson:
  ///   * If completed → `completed`
  ///   * If first lesson OR immediately preceding lesson is completed → `unlocked`
  ///   * Otherwise → `locked`
  LessonAccessState accessStateFor(String lessonId) {
    if (completedLessonIds.contains(lessonId)) {
      return LessonAccessState.completed;
    }
    final ordered = orderedLessons;
    final idx = ordered.indexWhere((l) => l.id == lessonId);
    if (idx <= 0) return LessonAccessState.unlocked;
    final prevId = ordered[idx - 1].id;
    return completedLessonIds.contains(prevId)
        ? LessonAccessState.unlocked
        : LessonAccessState.locked;
  }

  int get completedCount =>
      lessons.where((l) => completedLessonIds.contains(l.id)).length;

  int get totalCount => lessons.length;

  double get progressFraction =>
      totalCount == 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);

  int get progressPercent => (progressFraction * 100).round();

  bool get isCourseCompleted => totalCount > 0 && completedCount == totalCount;

  /// First incomplete unlocked lesson (used by "Resume Course").
  CourseLesson? get resumeLesson {
    final ordered = orderedLessons;
    if (ordered.isEmpty) return null;
    for (final lesson in ordered) {
      if (!completedLessonIds.contains(lesson.id)) {
        return lesson;
      }
    }
    return ordered.last;
  }

  List<CourseLesson> lessonsForTradition(String traditionId) {
    final dayIds = days
        .where((d) => d.traditionId == traditionId)
        .map((d) => d.id)
        .toSet();
    return orderedLessons
        .where((l) => dayIds.contains(l.therapyDayId))
        .toList(growable: false);
  }

  int completedLessonsForTradition(String traditionId) {
    return lessonsForTradition(traditionId)
        .where((l) => completedLessonIds.contains(l.id))
        .length;
  }

  CourseDay? dayForLesson(CourseLesson lesson) {
    for (final d in days) {
      if (d.id == lesson.therapyDayId) return d;
    }
    return null;
  }

  CourseTradition? traditionById(String id) {
    for (final t in traditions) {
      if (t.id == id) return t;
    }
    return null;
  }

  CourseLesson? lessonById(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<CourseEvidenceSource> evidenceForLesson(CourseLesson lesson) {
    if (lesson.techniqueId == null) return const [];
    return evidenceSources
        .where((e) => e.techniqueId == lesson.techniqueId)
        .toList(growable: false);
  }

  CourseOverviewData copyWith({Set<String>? completedLessonIds}) {
    return CourseOverviewData(
      isConfigured: isConfigured,
      isAuthenticated: isAuthenticated,
      traditions: traditions,
      days: days,
      lessons: lessons,
      evidenceSources: evidenceSources,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
    );
  }
}
