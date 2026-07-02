// User model
class User {
  final int userId;
  final String username;
  final String password;
  final String fullName;
  final String roleCategory; // 'Student', 'Teacher', 'Admin'

  User({
    required this.userId,
    required this.username,
    required this.password,
    required this.fullName,
    required this.roleCategory,
  });
}

// Student Profile model
class StudentProfile {
  final int studentId;
  final int userId;
  final int assignedTeacher;
  final String specialNeedCategory;
  final String className;
  final String parentsName;
  final String parentsPhoneNumber;
  final String progressNote; // teacher's note on this student's progress

  StudentProfile({
    required this.studentId,
    required this.userId,
    required this.assignedTeacher,
    required this.specialNeedCategory,
    required this.className,
    required this.parentsName,
    required this.parentsPhoneNumber,
    this.progressNote = '',
  });
}

// Teacher Profile model
class TeacherProfile {
  final int teacherId;
  final int userId;

  TeacherProfile({
    required this.teacherId,
    required this.userId,
  });
}

// Tasmik_Iqra model for progress tracking
class TasmikIqra {
  final int tasmikId;
  final int studentId;
  final int teacherId;
  final int iqraLevel;
  final int pageNumber;
  final int scaleRating; // 1-5
  final String evaluationDate;

  TasmikIqra({
    required this.tasmikId,
    required this.studentId,
    required this.teacherId,
    required this.iqraLevel,
    required this.pageNumber,
    required this.scaleRating,
    required this.evaluationDate,
  });
}