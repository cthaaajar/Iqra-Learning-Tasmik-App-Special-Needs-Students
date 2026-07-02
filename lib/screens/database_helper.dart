import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'tasmik_app.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Adds the teacher's free-text progress note per student.
      await db.execute(
        "ALTER TABLE student_profiles ADD COLUMN progressNote TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create users table
    await db.execute('''
      CREATE TABLE users(
        userId INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        fullName TEXT NOT NULL,
        roleCategory TEXT NOT NULL
      )
    ''');

    // Create teacher_profiles table
    await db.execute('''
      CREATE TABLE teacher_profiles(
        teacherId INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        FOREIGN KEY(userId) REFERENCES users(userId) ON DELETE CASCADE
      )
    ''');

    // Create student_profiles table
    // assignedTeacher = 0 means the student has not been assigned to any teacher yet
    await db.execute('''
      CREATE TABLE student_profiles(
        studentId INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        assignedTeacher INTEGER NOT NULL DEFAULT 0,
        specialNeedCategory TEXT NOT NULL,
        className TEXT NOT NULL,
        parentsName TEXT NOT NULL,
        parentsPhoneNumber TEXT NOT NULL,
        progressNote TEXT NOT NULL DEFAULT '',
        FOREIGN KEY(userId) REFERENCES users(userId) ON DELETE CASCADE
      )
    ''');

    // Create tasmik_iqra table
    await db.execute('''
      CREATE TABLE tasmik_iqra(
        tasmikId INTEGER PRIMARY KEY AUTOINCREMENT,
        studentId INTEGER NOT NULL,
        teacherId INTEGER NOT NULL,
        iqraLevel INTEGER NOT NULL,
        pageNumber INTEGER NOT NULL,
        scaleRating INTEGER NOT NULL,
        evaluationDate TEXT NOT NULL,
        FOREIGN KEY(studentId) REFERENCES student_profiles(studentId),
        FOREIGN KEY(teacherId) REFERENCES teacher_profiles(teacherId)
      )
    ''');

    // Insert initial data
    await _insertInitialData(db);
  }

  Future<void> _insertInitialData(Database db) async {
    // Insert users
    await db.insert('users', {
      'username': 'cikguummi',
      'password': 'teacher123',
      'fullName': 'Cikgu Ummi',
      'roleCategory': 'Teacher',
    });

    await db.insert('users', {
      'username': 'AinaSuhana',
      'password': 'student123',
      'fullName': 'Aina Suhana Binti Widaad',
      'roleCategory': 'Student',
    });

    await db.insert('users', {
      'username': 'admin',
      'password': 'admin123',
      'fullName': 'Admin 1 SK Bukit Soga',
      'roleCategory': 'Admin',
    });

    // Get user IDs
    List<Map<String, dynamic>> users = await db.query('users');
    int teacherUserId =
    users.firstWhere((u) => u['username'] == 'cikguummi')['userId'];
    int studentUserId =
    users.firstWhere((u) => u['username'] == 'AinaSuhana')['userId'];

    // Insert teacher profile
    await db.insert('teacher_profiles', {
      'userId': teacherUserId,
    });

    List<Map<String, dynamic>> teachers = await db.query('teacher_profiles');
    int teacherId = teachers.first['teacherId'];

    // Insert student profile — assigned to Cikgu Ummi
    await db.insert('student_profiles', {
      'userId': studentUserId,
      'assignedTeacher': teacherId,
      'specialNeedCategory': 'Autism',
      'className': 'Syafie',
      'parentsName': 'Widaad Bin Hanif',
      'parentsPhoneNumber': '0123456789',
    });
  }

  // ─── USER CRUD ───────────────────────────────────────────────────────────────

  Future<User?> authenticateUser(String username, String password) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    if (result.isNotEmpty) {
      return User(
        userId: result[0]['userId'],
        username: result[0]['username'],
        password: result[0]['password'],
        fullName: result[0]['fullName'],
        roleCategory: result[0]['roleCategory'],
      );
    }
    return null;
  }

  Future<List<User>> getAllUsers() async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query('users');
    return result
        .map((map) => User(
      userId: map['userId'],
      username: map['username'],
      password: map['password'],
      fullName: map['fullName'],
      roleCategory: map['roleCategory'],
    ))
        .toList();
  }

  Future<List<User>> getUsersByRole(String role) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'roleCategory = ?',
      whereArgs: [role],
    );
    return result
        .map((map) => User(
      userId: map['userId'],
      username: map['username'],
      password: map['password'],
      fullName: map['fullName'],
      roleCategory: map['roleCategory'],
    ))
        .toList();
  }

  Future<int> insertUser(User user) async {
    Database db = await database;
    return await db.insert('users', {
      'username': user.username,
      'password': user.password,
      'fullName': user.fullName,
      'roleCategory': user.roleCategory,
    });
  }

  Future<int> updateUser(User user) async {
    Database db = await database;
    return await db.update(
      'users',
      {
        'username': user.username,
        'password': user.password,
        'fullName': user.fullName,
        'roleCategory': user.roleCategory,
      },
      where: 'userId = ?',
      whereArgs: [user.userId],
    );
  }

  Future<int> deleteUser(int userId) async {
    Database db = await database;
    return await db.delete(
      'users',
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  // ─── TEACHER PROFILE ─────────────────────────────────────────────────────────

  Future<TeacherProfile?> getTeacherByUserId(int userId) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'teacher_profiles',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    if (result.isNotEmpty) {
      return TeacherProfile(
        teacherId: result[0]['teacherId'],
        userId: result[0]['userId'],
      );
    }
    return null;
  }

  Future<List<TeacherProfile>> getAllTeachers() async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query('teacher_profiles');
    return result
        .map((map) => TeacherProfile(
      teacherId: map['teacherId'],
      userId: map['userId'],
    ))
        .toList();
  }

  Future<int> insertTeacherProfile(TeacherProfile profile) async {
    Database db = await database;
    return await db.insert('teacher_profiles', {
      'userId': profile.userId,
    });
  }

  /// Returns a joined list of all teachers with their User fullName.
  /// Each map has keys: teacherId, userId, fullName
  Future<List<Map<String, dynamic>>> getAllTeachersWithName() async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT t.teacherId, t.userId, u.fullName
      FROM teacher_profiles t
      JOIN users u ON t.userId = u.userId
      ORDER BY u.fullName ASC
    ''');
  }

  // ─── STUDENT PROFILE ─────────────────────────────────────────────────────────

  Future<StudentProfile?> getStudentByUserId(int userId) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'student_profiles',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    if (result.isNotEmpty) {
      return _mapToStudentProfile(result[0]);
    }
    return null;
  }

  Future<List<StudentProfile>> getAllStudents() async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query('student_profiles');
    return result.map(_mapToStudentProfile).toList();
  }

  /// Returns all students assigned to the given teacherId.
  /// Joined with users table to include fullName.
  Future<List<Map<String, dynamic>>> getStudentsByTeacher(int teacherId) async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT sp.studentId, sp.userId, sp.assignedTeacher,
             sp.specialNeedCategory, sp.className,
             sp.parentsName, sp.parentsPhoneNumber, sp.progressNote,
             u.fullName, u.username
      FROM student_profiles sp
      JOIN users u ON sp.userId = u.userId
      WHERE sp.assignedTeacher = ?
      ORDER BY u.fullName ASC
    ''', [teacherId]);
  }

  /// Returns all students with NO teacher assigned yet (assignedTeacher = 0).
  /// Joined with users table to include fullName.
  Future<List<Map<String, dynamic>>> getUnassignedStudents() async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT sp.studentId, sp.userId, sp.assignedTeacher,
             sp.specialNeedCategory, sp.className,
             sp.parentsName, sp.parentsPhoneNumber,
             u.fullName, u.username
      FROM student_profiles sp
      JOIN users u ON sp.userId = u.userId
      WHERE sp.assignedTeacher = 0
      ORDER BY sp.className ASC, u.fullName ASC
    ''');
  }

  /// Assigns a student (by studentId) to a teacher (by teacherId).
  Future<int> assignStudentToTeacher(int studentId, int teacherId) async {
    Database db = await database;
    return await db.update(
      'student_profiles',
      {'assignedTeacher': teacherId},
      where: 'studentId = ?',
      whereArgs: [studentId],
    );
  }

  /// Removes the teacher assignment from a student (sets assignedTeacher = 0).
  Future<int> unassignStudent(int studentId) async {
    Database db = await database;
    return await db.update(
      'student_profiles',
      {'assignedTeacher': 0},
      where: 'studentId = ?',
      whereArgs: [studentId],
    );
  }

  Future<int> insertStudentProfile(StudentProfile profile) async {
    Database db = await database;
    return await db.insert('student_profiles', {
      'userId': profile.userId,
      'assignedTeacher': profile.assignedTeacher,
      'specialNeedCategory': profile.specialNeedCategory,
      'className': profile.className,
      'parentsName': profile.parentsName,
      'parentsPhoneNumber': profile.parentsPhoneNumber,
    });
  }

  Future<int> updateStudentProfile(StudentProfile profile) async {
    Database db = await database;
    return await db.update(
      'student_profiles',
      {
        'specialNeedCategory': profile.specialNeedCategory,
        'className': profile.className,
        'parentsName': profile.parentsName,
        'parentsPhoneNumber': profile.parentsPhoneNumber,
      },
      where: 'userId = ?',
      whereArgs: [profile.userId],
    );
  }

  Future<int> deleteStudentProfile(int userId) async {
    Database db = await database;
    return await db.delete(
      'student_profiles',
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  /// Updates only the teacher's free-text progress note for a student.
  Future<int> updateStudentNote(int studentId, String note) async {
    Database db = await database;
    return await db.update(
      'student_profiles',
      {'progressNote': note},
      where: 'studentId = ?',
      whereArgs: [studentId],
    );
  }

  // ─── TASMIK / IQRA RECORDS ───────────────────────────────────────────────────

  /// Returns all recorded MS pages (1-30) for a given student + Iqra level,
  /// ordered by pageNumber.
  Future<List<TasmikIqra>> getTasmikRecords(int studentId, int iqraLevel) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'tasmik_iqra',
      where: 'studentId = ? AND iqraLevel = ?',
      whereArgs: [studentId, iqraLevel],
      orderBy: 'pageNumber ASC',
    );
    return result.map(_mapToTasmikIqra).toList();
  }

  /// Inserts a new Tasmik record, or updates the existing one when a record
  /// already exists for the same studentId + iqraLevel + pageNumber (MS).
  /// This keeps exactly one row per MS page per student/level.
  Future<int> upsertTasmikRecord({
    required int studentId,
    required int teacherId,
    required int iqraLevel,
    required int pageNumber,
    required int scaleRating,
    required String evaluationDate,
  }) async {
    Database db = await database;
    List<Map<String, dynamic>> existing = await db.query(
      'tasmik_iqra',
      where: 'studentId = ? AND iqraLevel = ? AND pageNumber = ?',
      whereArgs: [studentId, iqraLevel, pageNumber],
    );

    if (existing.isNotEmpty) {
      int tasmikId = existing[0]['tasmikId'];
      return await db.update(
        'tasmik_iqra',
        {
          'teacherId': teacherId,
          'scaleRating': scaleRating,
          'evaluationDate': evaluationDate,
        },
        where: 'tasmikId = ?',
        whereArgs: [tasmikId],
      );
    } else {
      return await db.insert('tasmik_iqra', {
        'studentId': studentId,
        'teacherId': teacherId,
        'iqraLevel': iqraLevel,
        'pageNumber': pageNumber,
        'scaleRating': scaleRating,
        'evaluationDate': evaluationDate,
      });
    }
  }

  /// Returns how many distinct MS pages (out of 30) have been recorded for
  /// each Iqra level for a given student. Key = iqraLevel, value = count.
  /// Used to decide whether the IQRO' button should turn green.
  Future<Map<int, int>> getCompletionCountsByLevel(int studentId) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT iqraLevel, COUNT(DISTINCT pageNumber) as cnt
      FROM tasmik_iqra
      WHERE studentId = ?
      GROUP BY iqraLevel
    ''', [studentId]);

    Map<int, int> counts = {};
    for (var row in result) {
      counts[row['iqraLevel'] as int] = row['cnt'] as int;
    }
    return counts;
  }

  /// True only when all 30 MS pages have a scale recorded for the given
  /// student + Iqra level.
  Future<bool> isIqraLevelComplete(int studentId, int iqraLevel) async {
    Map<int, int> counts = await getCompletionCountsByLevel(studentId);
    return (counts[iqraLevel] ?? 0) >= 30;
  }

  /// Returns the student's furthest recorded progress as
  /// {'iqraLevel': X, 'pageNumber': Y}, or null if nothing has been
  /// recorded yet. Used to show "Iqra' X - M/S Y" on the progress list.
  Future<Map<String, int>?> getCurrentProgress(int studentId) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'tasmik_iqra',
      where: 'studentId = ?',
      whereArgs: [studentId],
      orderBy: 'iqraLevel DESC, pageNumber DESC',
      limit: 1,
    );
    if (result.isEmpty) return null;
    return {
      'iqraLevel': result[0]['iqraLevel'] as int,
      'pageNumber': result[0]['pageNumber'] as int,
    };
  }

  TasmikIqra _mapToTasmikIqra(Map<String, dynamic> map) {
    return TasmikIqra(
      tasmikId: map['tasmikId'],
      studentId: map['studentId'],
      teacherId: map['teacherId'],
      iqraLevel: map['iqraLevel'],
      pageNumber: map['pageNumber'],
      scaleRating: map['scaleRating'],
      evaluationDate: map['evaluationDate'],
    );
  }

  // ─── HELPERS ─────────────────────────────────────────────────────────────────

  StudentProfile _mapToStudentProfile(Map<String, dynamic> map) {
    return StudentProfile(
      studentId: map['studentId'],
      userId: map['userId'],
      assignedTeacher: map['assignedTeacher'],
      specialNeedCategory: map['specialNeedCategory'],
      className: map['className'],
      parentsName: map['parentsName'],
      parentsPhoneNumber: map['parentsPhoneNumber'],
      progressNote: (map['progressNote'] as String?) ?? '',
    );
  }

  /// Legacy helper kept for dropdown usage elsewhere.
  Future<List<Map<String, dynamic>>> getAllTeachersList() async {
    return getAllTeachersWithName();
  }
}