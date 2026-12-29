import 'package:ai_study_assistant/features/auth/presentation/sign_up/sign_up_controller.dart';
import 'package:ai_study_assistant/features/profile/domain/student_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentProfile.toJson', () {
    test('drops fields from the other education branch', () {
      // A student typed a course, then switched to secondary school.
      const p = StudentProfile(
        firstName: ' Ada ',
        level: EducationLevel.secondary,
        schoolClass: 'SS1',
        stream: SchoolStream.arts,
        course: 'Law',
        universityLevel: '200L',
      );
      final json = p.toJson();
      expect(json['first_name'], 'Ada'); // trimmed
      expect(json['course'], isNull);
      expect(json['university_level'], isNull);
      expect(json['stream'], 'arts');
    });

    test('drops the stream for JSS classes', () {
      const p = StudentProfile(
        level: EducationLevel.secondary,
        schoolClass: 'JSS3',
        stream: SchoolStream.science,
      );
      expect(p.toJson()['stream'], isNull);
    });

    test('round-trips through fromJson', () {
      const p = StudentProfile(
        firstName: 'Bayo',
        lastName: 'Adewale',
        level: EducationLevel.university,
        course: 'Computer Science',
        universityLevel: '300L',
        hardSubjects: ['Calculus'],
        explanationStyle: ExplanationStyle.detailed,
        studyGoal: 'First class',
      );
      final back = StudentProfile.fromJson(p.toJson());
      expect(back.course, 'Computer Science');
      expect(back.universityLevel, '300L');
      expect(back.hardSubjects, ['Calculus']);
      expect(back.explanationStyle, ExplanationStyle.detailed);
      expect(back.summary, '300L · Computer Science');
    });
  });

  group('isStepComplete', () {
    test('name step needs valid first and last names', () {
      expect(isStepComplete(SignUpStep.name, const StudentProfile()), isFalse);
      expect(
        isStepComplete(
          SignUpStep.name,
          const StudentProfile(firstName: 'Ada', lastName: 'Bello'),
        ),
        isTrue,
      );
    });

    test('secondary details need a stream only from SS1 up', () {
      const jss = StudentProfile(
        level: EducationLevel.secondary,
        schoolClass: 'JSS2',
      );
      expect(isStepComplete(SignUpStep.details, jss), isTrue);

      final ss = jss.copyWith(schoolClass: 'SS2');
      expect(isStepComplete(SignUpStep.details, ss), isFalse);
      expect(
        isStepComplete(
          SignUpStep.details,
          ss.copyWith(stream: SchoolStream.science),
        ),
        isTrue,
      );
    });

    test('university details need a course and a level', () {
      const p = StudentProfile(level: EducationLevel.university);
      expect(isStepComplete(SignUpStep.details, p), isFalse);
      expect(
        isStepComplete(SignUpStep.details, p.copyWith(course: 'Law')),
        isFalse,
      );
      expect(
        isStepComplete(
          SignUpStep.details,
          p.copyWith(course: 'Law', universityLevel: '100L'),
        ),
        isTrue,
      );
    });

    test('preferences need an explanation style', () {
      expect(
        isStepComplete(SignUpStep.preferences, const StudentProfile()),
        isFalse,
      );
      expect(
        isStepComplete(
          SignUpStep.preferences,
          const StudentProfile(explanationStyle: ExplanationStyle.simple),
        ),
        isTrue,
      );
    });
  });
}
