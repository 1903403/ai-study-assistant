/// Everything we know about a student's studies.
///
/// It is collected once during sign-up and later sent to the AI service, which
/// turns it into the system prompt ("You are tutoring an SS2 science student
/// preparing for WAEC who prefers step-by-step explanations…"). The more
/// context here, the better pitched the AI's answers.
library;

/// Secondary school or university. Stored in the database as [dbValue].
enum EducationLevel {
  secondary('secondary', 'Secondary school'),
  university('university', 'University');

  const EducationLevel(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static EducationLevel? fromDb(String? v) =>
      values.where((e) => e.dbValue == v).firstOrNull;
}

/// Secondary-school stream (only for SS1–SS3).
enum SchoolStream {
  science('science', 'Science'),
  arts('arts', 'Arts'),
  commercial('commercial', 'Commercial');

  const SchoolStream(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static SchoolStream? fromDb(String? v) =>
      values.where((e) => e.dbValue == v).firstOrNull;
}

/// How the student likes things explained. Goes straight into the AI prompt.
enum ExplanationStyle {
  simple('simple', 'Keep it simple', 'Short, plain-language answers'),
  detailed('detailed', 'In depth', 'Full explanations with background'),
  stepByStep('step_by_step', 'Step by step', 'Break every problem into steps');

  const ExplanationStyle(this.dbValue, this.label, this.description);
  final String dbValue;
  final String label;
  final String description;

  static ExplanationStyle? fromDb(String? v) =>
      values.where((e) => e.dbValue == v).firstOrNull;
}

/// Option lists shown in the onboarding screens.
abstract final class ProfileOptions {
  static const secondaryClasses = ['JSS1', 'JSS2', 'JSS3', 'SS1', 'SS2', 'SS3'];
  static const universityLevels = [
    '100L',
    '200L',
    '300L',
    '400L',
    '500L',
    '600L',
  ];
  static const exams = ['WAEC', 'NECO', 'JAMB', 'GCE', 'BECE'];

  /// Classes where a stream (science/arts/commercial) applies.
  static bool hasStream(String? schoolClass) =>
      schoolClass != null && schoolClass.startsWith('SS');

  static const secondarySubjects = [
    'Mathematics',
    'English',
    'Physics',
    'Chemistry',
    'Biology',
    'Further Maths',
    'Economics',
    'Accounting',
    'Commerce',
    'Government',
    'Literature',
    'CRS / IRS',
    'Geography',
    'Agric Science',
    'Computer Studies',
  ];

  static const universitySubjects = [
    'Calculus',
    'Statistics',
    'Physics',
    'Chemistry',
    'Programming',
    'Economics',
    'Accounting',
    'Anatomy',
    'Law',
    'Writing & essays',
    'Research methods',
  ];
}

/// The student's profile. Immutable: use [copyWith] to change a field.
class StudentProfile {
  const StudentProfile({
    this.firstName = '',
    this.lastName = '',
    this.level,
    this.schoolClass,
    this.stream,
    this.exams = const [],
    this.institution,
    this.course,
    this.universityLevel,
    this.hardSubjects = const [],
    this.explanationStyle,
    this.studyGoal,
  });

  final String firstName;
  final String lastName;
  final EducationLevel? level;

  // Secondary-school fields
  final String? schoolClass; // e.g. "SS2"
  final SchoolStream? stream;
  final List<String> exams; // e.g. ["WAEC", "JAMB"]

  // University fields
  final String? institution; // optional
  final String? course; // e.g. "Computer Science"
  final String? universityLevel; // e.g. "300L"

  // AI preferences
  final List<String> hardSubjects;
  final ExplanationStyle? explanationStyle;
  final String? studyGoal;

  StudentProfile copyWith({
    String? firstName,
    String? lastName,
    EducationLevel? level,
    String? schoolClass,
    SchoolStream? stream,
    bool clearStream = false,
    List<String>? exams,
    String? institution,
    String? course,
    String? universityLevel,
    List<String>? hardSubjects,
    ExplanationStyle? explanationStyle,
    String? studyGoal,
  }) {
    return StudentProfile(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      level: level ?? this.level,
      schoolClass: schoolClass ?? this.schoolClass,
      // `clearStream` lets us remove the stream when a JSS class is picked
      // (copyWith can't otherwise tell "set to null" from "leave alone").
      stream: clearStream ? null : (stream ?? this.stream),
      exams: exams ?? this.exams,
      institution: institution ?? this.institution,
      course: course ?? this.course,
      universityLevel: universityLevel ?? this.universityLevel,
      hardSubjects: hardSubjects ?? this.hardSubjects,
      explanationStyle: explanationStyle ?? this.explanationStyle,
      studyGoal: studyGoal ?? this.studyGoal,
    );
  }

  /// Converts to the column names used in the `profiles` table (and in the
  /// sign-up metadata the database trigger reads). Only fields relevant to
  /// the chosen level are included, so stale answers from the other branch
  /// (e.g. a course typed before switching to secondary) are never saved.
  Map<String, dynamic> toJson() {
    final isSecondary = level == EducationLevel.secondary;
    final isUniversity = level == EducationLevel.university;
    return {
      'first_name': firstName.trim(),
      'last_name': lastName.trim(),
      'education_level': level?.dbValue,
      'school_class': isSecondary ? schoolClass : null,
      'stream': isSecondary && ProfileOptions.hasStream(schoolClass)
          ? stream?.dbValue
          : null,
      'exams': isSecondary ? exams : <String>[],
      'institution': isUniversity ? _blankToNull(institution) : null,
      'course': isUniversity ? _blankToNull(course) : null,
      'university_level': isUniversity ? universityLevel : null,
      'hard_subjects': hardSubjects,
      'explanation_style': explanationStyle?.dbValue,
      'study_goal': _blankToNull(studyGoal),
    };
  }

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    List<String> list(Object? v) =>
        (v as List?)?.map((e) => e.toString()).toList() ?? const [];
    return StudentProfile(
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      level: EducationLevel.fromDb(json['education_level'] as String?),
      schoolClass: json['school_class'] as String?,
      stream: SchoolStream.fromDb(json['stream'] as String?),
      exams: list(json['exams']),
      institution: json['institution'] as String?,
      course: json['course'] as String?,
      universityLevel: json['university_level'] as String?,
      hardSubjects: list(json['hard_subjects']),
      explanationStyle: ExplanationStyle.fromDb(
        json['explanation_style'] as String?,
      ),
      studyGoal: json['study_goal'] as String?,
    );
  }

  /// A one-line summary for the UI, e.g. "SS2 · Science" or "300L · Law".
  String get summary {
    if (level == EducationLevel.secondary) {
      return [schoolClass, stream?.label].whereType<String>().join(' · ');
    }
    return [universityLevel, course].whereType<String>().join(' · ');
  }

  static String? _blankToNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
