const int kReportDescriptionMinLength = 5;
const int kReportDescriptionMaxLength = 2000;

enum ReportSource {
  hymn('hymn', ReportCategory.typo),
  reading('reading', ReportCategory.typo),
  catechism('catechism', ReportCategory.typo),
  confession('confession', ReportCategory.typo),
  general('general', ReportCategory.bug);

  final String wireValue;
  final ReportCategory defaultCategory;

  const ReportSource(this.wireValue, this.defaultCategory);
}

enum ReportCategory {
  typo('typo', 'Typo / Text Mistake', 'Mali sa Teksto / Baybay'),
  chords('chords', 'Chord / Music Mistake', 'Mali sa Chords / Musika'),
  translation('translation', 'Translation Issue', 'Mali sa Salin'),
  bug('bug', 'App Bug', 'Problema sa App'),
  suggestion('suggestion', 'Suggestion / Feedback', 'Mungkahi / Puna'),
  other('other', 'Other', 'Iba Pa');

  final String wireValue;
  final String label;
  final String labelTl;

  const ReportCategory(this.wireValue, this.label, this.labelTl);

  String labelFor({required bool isTagalog}) => isTagalog ? labelTl : label;
}

class ReportContext {
  final ReportSource source;
  final String label;
  final int? itemNumber;
  final bool? isUnnumbered;
  final String? title;
  final String? language;
  final String? soundingKey;
  final String? originalKey;
  final int? capo;
  final String? scriptureReference;

  const ReportContext({
    required this.source,
    required this.label,
    this.itemNumber,
    this.isUnnumbered,
    this.title,
    this.language,
    this.soundingKey,
    this.originalKey,
    this.capo,
    this.scriptureReference,
  });

  factory ReportContext.hymn({
    required int? hymnNumber,
    required bool isUnnumbered,
    required String hymnTitle,
    required String language,
    required String soundingKey,
    required String originalKey,
    required int capo,
  }) {
    final normalizedLang = _normalizeLanguage(language);
    final effectiveUnnumbered = isUnnumbered || hymnNumber == null;
    final cleanTitle = hymnTitle.trim();
    final rawLabel = effectiveUnnumbered
        ? 'Hymn (Unnumbered, $normalizedLang) – $cleanTitle'
        : 'Hymn #$hymnNumber ($normalizedLang) – $cleanTitle';

    return ReportContext(
      source: ReportSource.hymn,
      label: _truncate(rawLabel, 300),
      itemNumber: effectiveUnnumbered ? null : hymnNumber,
      isUnnumbered: effectiveUnnumbered,
      title: _truncate(cleanTitle, 200),
      language: normalizedLang,
      soundingKey: _truncate(soundingKey.trim(), 16),
      originalKey: _truncate(originalKey.trim(), 16),
      capo: capo.clamp(0, 11),
    );
  }

  factory ReportContext.reading({
    required int number,
    required String title,
    required String scriptureReference,
  }) {
    final cleanTitle = title.trim();
    final cleanRef = scriptureReference.trim();
    return ReportContext(
      source: ReportSource.reading,
      label: _truncate('Tugunang Pagbasa #$number – $cleanTitle', 300),
      itemNumber: number,
      title: _truncate(cleanTitle, 200),
      language: 'TL',
      scriptureReference: cleanRef.isEmpty ? null : _truncate(cleanRef, 200),
    );
  }

  factory ReportContext.catechism({
    required int number,
    required String questionText,
    required String language,
  }) {
    final normalizedLang = _normalizeLanguage(language);
    final cleanQuestion = questionText.trim();
    return ReportContext(
      source: ReportSource.catechism,
      label: _truncate(
        'Shorter Catechism Q.$number ($normalizedLang) – $cleanQuestion',
        300,
      ),
      itemNumber: number,
      title: _truncate(cleanQuestion, 200),
      language: normalizedLang,
    );
  }

  factory ReportContext.confession({
    required int chapterNumber,
    required String chapterTitle,
    String language = 'EN',
  }) {
    final normalizedLang = _normalizeLanguage(language);
    final cleanTitle = chapterTitle.trim();
    return ReportContext(
      source: ReportSource.confession,
      label: _truncate(
        'Westminster Confession Ch.$chapterNumber ($normalizedLang) – $cleanTitle',
        300,
      ),
      itemNumber: chapterNumber,
      title: _truncate(cleanTitle, 200),
      language: normalizedLang,
    );
  }

  const ReportContext.general()
    : source = ReportSource.general,
      label = 'General / App-wide',
      itemNumber = null,
      isUnnumbered = null,
      title = 'General / App-wide',
      language = null,
      soundingKey = null,
      originalKey = null,
      capo = null,
      scriptureReference = null;

  Map<String, Object?> toJson() {
    return {
      'label': label,
      'itemNumber': itemNumber,
      'isUnnumbered': isUnnumbered,
      'title': title,
      'language': language,
      'soundingKey': soundingKey,
      'originalKey': originalKey,
      'capo': capo,
      'scriptureReference': scriptureReference,
    };
  }

  static String _normalizeLanguage(String language) {
    final upper = language.trim().toUpperCase();
    return upper == 'TL' ? 'TL' : 'EN';
  }

  static String _truncate(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return '${trimmed.substring(0, maxLength - 1)}…';
  }
}

class ReportPayload {
  final ReportContext context;
  final ReportCategory category;
  final String description;
  final String appVersion;
  final String platform;

  const ReportPayload({
    required this.context,
    required this.category,
    required this.description,
    required this.appVersion,
    required this.platform,
  });

  Map<String, Object?> toJson() {
    return {
      'source': context.source.wireValue,
      'category': category.wireValue,
      'description': description.trim(),
      'website': '',
      'context': context.toJson(),
      'appVersion': appVersion,
      'platform': platform,
    };
  }

  String toClipboardText() {
    final lines = <String>[
      'Presby Hymns — Issue / Feedback Report',
      'Context: ${context.label}',
      if (context.source == ReportSource.hymn &&
          context.soundingKey != null &&
          context.originalKey != null)
        'Musical Key: ${context.soundingKey} (Original ${context.originalKey}, Capo ${context.capo ?? 0})',
      if (context.source == ReportSource.reading &&
          context.scriptureReference != null &&
          context.scriptureReference!.isNotEmpty)
        'Scripture: ${context.scriptureReference}',
      'Category: ${category.label}',
      'Platform: $platform',
      'App Version: $appVersion',
      '---',
      description.trim(),
    ];
    return lines.join('\n');
  }
}

enum ReportFailureKind {
  unconfigured,
  validation,
  unauthorized,
  rateLimited,
  serverError,
  timeout,
  network,
}

sealed class ReportResult {
  const ReportResult();
}

class ReportSuccess extends ReportResult {
  const ReportSuccess();
}

class ReportFailure extends ReportResult {
  final ReportFailureKind kind;
  final int? statusCode;
  final String message;

  const ReportFailure({
    required this.kind,
    this.statusCode,
    required this.message,
  });
}
