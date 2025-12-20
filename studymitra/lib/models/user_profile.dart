class UserProfile {
  final String userId;
  final String name;
  final String email;
  final String? photoUrl;
  final String examType; // JEE, NEET, UPSC, CAT, BOARD
  final List<String> subjects;
  final Map<String, String> examDates;
  final DateTime createdAt;
  final DateTime lastActive;
  final Map<String, dynamic> preferences;

  UserProfile({
    required this.userId,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.examType,
    this.subjects = const [],
    this.examDates = const {},
    required this.createdAt,
    required this.lastActive,
    this.preferences = const {},
  });

  // Convert to Firestore document
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'examType': examType,
      'subjects': subjects,
      'examDates': examDates,
      'createdAt': createdAt.toIso8601String(),
      'lastActive': lastActive.toIso8601String(),
      'preferences': preferences,
    };
  }

  // Create from Firestore document
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      photoUrl: json['photoUrl'],
      examType: json['examType'] ?? 'BOARD',
      subjects: List<String>.from(json['subjects'] ?? []),
      examDates: Map<String, String>.from(json['examDates'] ?? {}),
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      lastActive: DateTime.parse(json['lastActive'] ?? DateTime.now().toIso8601String()),
      preferences: Map<String, dynamic>.from(json['preferences'] ?? {}),
    );
  }

  // Copy with modifications
  UserProfile copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? examType,
    List<String>? subjects,
    Map<String, String>? examDates,
    DateTime? lastActive,
    Map<String, dynamic>? preferences,
  }) {
    return UserProfile(
      userId: userId,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      examType: examType ?? this.examType,
      subjects: subjects ?? this.subjects,
      examDates: examDates ?? this.examDates,
      createdAt: createdAt,
      lastActive: lastActive ?? this.lastActive,
      preferences: preferences ?? this.preferences,
    );
  }
}

/// Exam type definitions
class ExamType {
  static const String JEE = 'JEE';
  static const String NEET = 'NEET';
  static const String UPSC = 'UPSC';
  static const String CAT = 'CAT';
  static const String BOARD = 'BOARD';

  static List<String> get allExams => [JEE, NEET, UPSC, CAT, BOARD];

  static String getDisplayName(String examType) {
    switch (examType) {
      case JEE:
        return 'JEE (Engineering)';
      case NEET:
        return 'NEET (Medical)';
      case UPSC:
        return 'UPSC (Civil Services)';
      case CAT:
        return 'CAT (MBA)';
      case BOARD:
        return 'Board Exams (10th/12th)';
      default:
        return examType;
    }
  }

  static String getDescription(String examType) {
    switch (examType) {
      case JEE:
        return 'Joint Entrance Examination for Engineering colleges (IIT, NIT, etc.)';
      case NEET:
        return 'National Eligibility cum Entrance Test for Medical & Dental colleges';
      case UPSC:
        return 'Union Public Service Commission for Civil Services (IAS, IPS, IFS)';
      case CAT:
        return 'Common Admission Test for MBA programs (IIM, etc.)';
      case BOARD:
        return 'CBSE, ICSE, State Board examinations';
      default:
        return '';
    }
  }

  static List<String> getDefaultSubjects(String examType) {
    switch (examType) {
      case JEE:
        return ['Physics', 'Chemistry', 'Mathematics'];
      case NEET:
        return ['Physics', 'Chemistry', 'Biology', 'Zoology', 'Botany'];
      case UPSC:
        return ['History', 'Geography', 'Polity', 'Economics', 'Science & Tech', 'Current Affairs'];
      case CAT:
        return ['Quantitative Aptitude', 'Verbal Ability', 'Data Interpretation', 'Logical Reasoning'];
      case BOARD:
        return ['Mathematics', 'Physics', 'Chemistry', 'Biology', 'English', 'Social Science'];
      default:
        return [];
    }
  }
}
