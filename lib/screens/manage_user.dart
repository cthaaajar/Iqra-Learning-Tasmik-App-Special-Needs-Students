import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../screens/database_helper.dart';

class ManageUserScreen extends StatefulWidget {
  const ManageUserScreen({Key? key}) : super(key: key);

  @override
  State<ManageUserScreen> createState() => _ManageUserScreenState();
}

class _ManageUserScreenState extends State<ManageUserScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              pinned: true,
              floating: true,
              snap: true,
              forceElevated: innerBoxIsScrolled,
              expandedHeight: 120,
              toolbarHeight: 60,
              scrolledUnderElevation: 6,
              elevation: 0,
              backgroundColor: Colors.teal[400],
              shadowColor: Colors.teal.withOpacity(0.4),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              flexibleSpace: FlexibleSpaceBar(
                titlePadding:
                const EdgeInsets.only(left: 56, bottom: 56, right: 16),
                title: Text(
                  'Manage User',
                  style: GoogleFonts.lora(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 2.0,
                  ),
                ),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.teal[600]!,
                        Colors.teal[400]!,
                      ],
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: Icon(
                        Icons.people_alt,
                        size: 60,
                        color: Colors.white.withOpacity(0.15),
                      ),
                    ),
                  ),
                ),
              ),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
                tabs: const [
                  Tab(text: 'TEACHER'),
                  Tab(text: 'STUDENT'),
                ],
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: const [
            _TeacherTabView(),
            _StudentTabView(),
          ],
        ),
      ),
    );
  }
}

// ─── TEACHER TAB ─────────────────────────────────────────────────────────────

class _TeacherTabView extends StatefulWidget {
  const _TeacherTabView({Key? key}) : super(key: key);

  @override
  State<_TeacherTabView> createState() => _TeacherTabViewState();
}

class _TeacherTabViewState extends State<_TeacherTabView> {
  late Future<List<User>> _teachersFuture;

  @override
  void initState() {
    super.initState();
    _loadTeachers();
  }

  void _loadTeachers() {
    setState(() {
      _teachersFuture = DatabaseHelper().getUsersByRole('Teacher');
    });
  }

  void _addTeacher() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const _UserFormScreen(role: 'Teacher'),
      ),
    );
    if (result == true) _loadTeachers();
  }

  void _editTeacher(User user) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _UserFormScreen(role: 'Teacher', existingUser: user),
      ),
    );
    if (result == true) _loadTeachers();
  }

  void _deleteTeacher(User user) async {
    final confirm = await _showDeleteDialog(context, user.fullName);
    if (confirm == true) {
      await DatabaseHelper().deleteUser(user.userId!);
      _loadTeachers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} has been removed.'),
            backgroundColor: Colors.red[400],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<User>>(
      future: _teachersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final teachers = snapshot.data ?? [];

        if (teachers.isEmpty) {
          return _EmptyState(
            icon: Icons.person_off,
            label: 'No teachers yet',
            onAdd: _addTeacher,
            color: Colors.teal[400]!,
          );
        }

        return FutureBuilder<List<TeacherProfile>>(
          future: DatabaseHelper().getAllTeachers(),
          builder: (context, profileSnapshot) {
            final profiles = profileSnapshot.data ?? [];

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: teachers.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return _AddButton(
                    label: 'Add New Teacher',
                    color: Colors.teal[400]!,
                    onTap: _addTeacher,
                  );
                }
                final u = teachers[i - 1];
                final profile = profiles.cast<TeacherProfile?>().firstWhere(
                      (p) => p?.userId == u.userId,
                  orElse: () => null,
                );
                return _UserCard(
                  user: u,
                  role: 'Teacher',
                  subtitle: profile != null
                      ? 'Teacher ID: T${profile.teacherId.toString().padLeft(3, '0')}'
                      : 'Teacher',
                  accentColor: Colors.teal[400]!,
                  onEdit: () => _editTeacher(u),
                  onDelete: () => _deleteTeacher(u),
                );
              },
            );
          },
        );
      },
    );
  }
}

// ─── STUDENT TAB ─────────────────────────────────────────────────────────────

class _StudentTabView extends StatefulWidget {
  const _StudentTabView({Key? key}) : super(key: key);

  @override
  State<_StudentTabView> createState() => _StudentTabViewState();
}

class _StudentTabViewState extends State<_StudentTabView> {
  late Future<List<User>> _studentsFuture;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  void _loadStudents() {
    setState(() {
      _studentsFuture = DatabaseHelper().getUsersByRole('Student');
    });
  }

  void _addStudent() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const _UserFormScreen(role: 'Student'),
      ),
    );
    if (result == true) _loadStudents();
  }

  void _editStudent(User user) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _UserFormScreen(role: 'Student', existingUser: user),
      ),
    );
    if (result == true) _loadStudents();
  }

  void _deleteStudent(User user) async {
    final confirm = await _showDeleteDialog(context, user.fullName);
    if (confirm == true) {
      await DatabaseHelper().deleteUser(user.userId!);
      _loadStudents();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} has been removed.'),
            backgroundColor: Colors.red[400],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<User>>(
      future: _studentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final students = snapshot.data ?? [];

        if (students.isEmpty) {
          return _EmptyState(
            icon: Icons.school_outlined,
            label: 'No students yet',
            onAdd: _addStudent,
            color: Colors.blue[700]!,
          );
        }

        return FutureBuilder<List<StudentProfile>>(
          future: DatabaseHelper().getAllStudents(),
          builder: (context, profileSnapshot) {
            final profiles = profileSnapshot.data ?? [];

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: students.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return _AddButton(
                    label: 'Add New Student',
                    color: Colors.blue[700]!,
                    onTap: _addStudent,
                  );
                }
                final u = students[i - 1];
                final profile = profiles.cast<StudentProfile?>().firstWhere(
                      (p) => p?.userId == u.userId,
                  orElse: () => null,
                );
                String studentSubtitle = 'Student';
                if (profile != null) {
                  final assigned = profile.assignedTeacher != 0
                      ? '${profile.specialNeedCategory} · Class ${profile.className}'
                      : 'Unassigned · Class ${profile.className}';
                  studentSubtitle = assigned;
                }
                return _UserCard(
                  user: u,
                  role: 'Student',
                  subtitle: studentSubtitle,
                  accentColor: Colors.blue[700]!,
                  onEdit: () => _editStudent(u),
                  onDelete: () => _deleteStudent(u),
                );
              },
            );
          },
        );
      },
    );
  }
}

// ─── SHARED WIDGETS ──────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  final User user;
  final String role;
  final String subtitle;
  final Color accentColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _UserCard({
    Key? key,
    required this.user,
    required this.role,
    required this.subtitle,
    required this.accentColor,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: accentColor.withOpacity(0.15),
              child: Icon(
                role == 'Teacher' ? Icons.person : Icons.school,
                color: accentColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${user.username}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                _IconBtn(
                  icon: Icons.edit_outlined,
                  color: Colors.teal[400]!,
                  onTap: onEdit,
                  tooltip: 'Edit',
                ),
                const SizedBox(height: 4),
                _IconBtn(
                  icon: Icons.delete_outline,
                  color: Colors.red[400]!,
                  onTap: onDelete,
                  tooltip: 'Delete',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String tooltip;

  const _IconBtn({
    Key? key,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onAdd;
  final Color color;

  const _EmptyState({
    Key? key,
    required this.icon,
    required this.label,
    required this.onAdd,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: color.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding:
              const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AddButton({
    Key? key,
    required this.label,
    required this.color,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── HELPER ──────────────────────────────────────────────────────────────────

Future<bool?> _showDeleteDialog(BuildContext context, String name) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Delete User'),
      content: Text('Remove "$name" from the system? This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red[400],
            foregroundColor: Colors.white,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}

// ─── USER FORM SCREEN ─────────────────────────────────────────────────────────

class _UserFormScreen extends StatefulWidget {
  final String role; // 'Teacher' or 'Student'
  final User? existingUser;

  const _UserFormScreen({
    Key? key,
    required this.role,
    this.existingUser,
  }) : super(key: key);

  @override
  State<_UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<_UserFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _passwordCtrl;

  // Student-only fields
  late final TextEditingController _parentNameCtrl;
  late final TextEditingController _parentPhoneCtrl;
  String _specialNeedCategory = 'Autism';
  String _className = 'Syafie';

  bool _obscurePassword = true;
  bool _isSaving = false;

  // Existing student profile loaded async for edit
  StudentProfile? _existingStudentProfile;
  bool _profileLoaded = false;

  bool get _isEdit => widget.existingUser != null;
  bool get _isTeacher => widget.role == 'Teacher';
  Color get _accentColor => _isTeacher ? Colors.teal[400]! : Colors.blue[700]!;

  final List<String> _specialNeedCategories = [
    'Autism',
    'Down Syndrome',
    'Slow Learner',
    'Hearing Impairment',
    'Visual Impairment',
    'Physical Disability',
    'Others',
  ];

  final List<String> _classOptions = [
    'Syafie',
    'Bukhari',
    'Muslim',
    'Tarmidzi',
    'Nawawi',
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _nameCtrl = TextEditingController(text: u?.fullName ?? '');
    _usernameCtrl = TextEditingController(text: u?.username ?? '');
    _passwordCtrl = TextEditingController(text: u?.password ?? '');
    _parentNameCtrl = TextEditingController();
    _parentPhoneCtrl = TextEditingController();

    if (!_isTeacher && u != null) {
      _loadStudentProfile(u.userId!);
    } else {
      _profileLoaded = true;
    }
  }

  Future<void> _loadStudentProfile(int userId) async {
    final profile = await DatabaseHelper().getStudentByUserId(userId);
    if (mounted) {
      setState(() {
        _existingStudentProfile = profile;
        _parentNameCtrl.text = profile?.parentsName ?? '';
        _parentPhoneCtrl.text = profile?.parentsPhoneNumber ?? '';
        _specialNeedCategory = profile?.specialNeedCategory ?? 'Autism';
        _className = profile?.className ?? 'Syafie';
        _profileLoaded = true;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _parentNameCtrl.dispose();
    _parentPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final db = DatabaseHelper();

    try {
      if (_isEdit) {
        await _updateUser(db);
      } else {
        await _createUser(db);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red[400],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _createUser(DatabaseHelper db) async {
    // Check for duplicate username
    final allUsers = await db.getAllUsers();
    final conflict = allUsers.any(
          (u) => u.username == _usernameCtrl.text.trim(),
    );
    if (conflict) throw Exception('Username already taken');

    final newUser = User(
      userId: 0, // SQLite will auto-assign
      username: _usernameCtrl.text.trim(),
      password: _passwordCtrl.text,
      fullName: _nameCtrl.text.trim(),
      roleCategory: widget.role,
    );

    final newUserId = await db.insertUser(newUser);

    if (_isTeacher) {
      await db.insertTeacherProfile(
        TeacherProfile(teacherId: 0, userId: newUserId),
      );
    } else {
      // assignedTeacher = 0 means unassigned; admin assigns later via Assigned Student screen
      await db.insertStudentProfile(
        StudentProfile(
          studentId: 0,
          userId: newUserId,
          assignedTeacher: 0,
          specialNeedCategory: _specialNeedCategory,
          className: _className,
          parentsName: _parentNameCtrl.text.trim(),
          parentsPhoneNumber: _parentPhoneCtrl.text.trim(),
        ),
      );
    }
  }

  Future<void> _updateUser(DatabaseHelper db) async {
    final u = widget.existingUser!;

    // Check for duplicate username (exclude self)
    final allUsers = await db.getAllUsers();
    final conflict = allUsers.any(
          (x) => x.username == _usernameCtrl.text.trim() && x.userId != u.userId,
    );
    if (conflict) throw Exception('Username already taken');

    await db.updateUser(
      User(
        userId: u.userId,
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text.trim(),
        roleCategory: u.roleCategory,
      ),
    );

    if (!_isTeacher && _existingStudentProfile != null) {
      await db.updateStudentProfile(
        StudentProfile(
          studentId: _existingStudentProfile!.studentId,
          userId: u.userId!,
          assignedTeacher: _existingStudentProfile!.assignedTeacher,
          specialNeedCategory: _specialNeedCategory,
          className: _className,
          parentsName: _parentNameCtrl.text.trim(),
          parentsPhoneNumber: _parentPhoneCtrl.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while fetching student profile for edit
    if (!_profileLoaded) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: _accentColor,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _accentColor,
        elevation: 0,
        title: Text(
          _isEdit ? 'Edit ${widget.role}' : 'Add New ${widget.role}',
          style: GoogleFonts.lora(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avatar
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: _accentColor.withOpacity(0.12),
                  child: Icon(
                    _isTeacher ? Icons.person : Icons.school,
                    size: 44,
                    color: _accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              _sectionLabel('Account Information'),
              const SizedBox(height: 12),

              _buildField(
                controller: _nameCtrl,
                label: 'Full Name',
                hint: _isTeacher ? 'e.g. Cikgu Siti Aminah' : 'e.g. Ahmad Bin Ali',
                icon: Icons.badge_outlined,
                accentColor: _accentColor,
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'Full name is required' : null,
              ),
              const SizedBox(height: 14),

              _buildField(
                controller: _usernameCtrl,
                label: 'Username',
                hint: _isTeacher ? 'e.g. cikgusiti' : 'e.g. ahmad2024',
                icon: Icons.alternate_email,
                accentColor: _accentColor,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Username is required';
                  return null;
                  // Duplicate check is done async in _save()
                },
              ),
              const SizedBox(height: 14),

              _buildPasswordField(accentColor: _accentColor),
              const SizedBox(height: 28),

              if (!_isTeacher) ...[
                _sectionLabel('Student Details'),
                const SizedBox(height: 12),

                _buildField(
                  controller: _parentNameCtrl,
                  label: 'Parent / Guardian Name',
                  hint: 'e.g. Ahmad Bin Ismail',
                  icon: Icons.family_restroom,
                  accentColor: _accentColor,
                  validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Parent name is required' : null,
                ),
                const SizedBox(height: 14),

                _buildField(
                  controller: _parentPhoneCtrl,
                  label: 'Parent Phone Number',
                  hint: 'e.g. 0123456789',
                  icon: Icons.phone_outlined,
                  accentColor: _accentColor,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Phone number is required';
                    if (!RegExp(r'^[0-9]{9,11}$').hasMatch(v.trim()))
                      return 'Enter a valid phone number';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _buildDropdown(
                  label: 'Special Need Category',
                  icon: Icons.accessibility_new_outlined,
                  value: _specialNeedCategory,
                  items: _specialNeedCategories,
                  accentColor: _accentColor,
                  onChanged: (v) => setState(() => _specialNeedCategory = v!),
                ),
                const SizedBox(height: 14),

                _buildDropdown(
                  label: 'Class',
                  icon: Icons.class_outlined,
                  value: _className,
                  items: _classOptions,
                  accentColor: _accentColor,
                  onChanged: (v) => setState(() => _className = v!),
                ),
                const SizedBox(height: 28),
              ],

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : Text(_isEdit ? 'Save Changes' : 'Add ${widget.role}'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.lora(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Colors.black87,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color accentColor,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: _inputDecoration(
        label: label,
        hint: hint,
        icon: icon,
        accentColor: accentColor,
      ),
    );
  }

  Widget _buildPasswordField({required Color accentColor}) {
    return TextFormField(
      controller: _passwordCtrl,
      obscureText: _obscurePassword,
      validator: (v) {
        if (v == null || v.isEmpty) return 'Password is required';
        if (v.length < 6) return 'At least 6 characters';
        return null;
      },
      decoration: _inputDecoration(
        label: 'Password',
        hint: '••••••••',
        icon: Icons.lock_outline,
        accentColor: accentColor,
      ).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: accentColor,
          ),
          onPressed: () =>
              setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required String value,
    required List<String> items,
    required Color accentColor,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      decoration: _inputDecoration(
        label: label,
        hint: '',
        icon: icon,
        accentColor: accentColor,
      ),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    required Color accentColor,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: accentColor, size: 20),
      labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
      filled: true,
      fillColor: Colors.grey[50],
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: accentColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red[400]!),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red[400]!, width: 2),
      ),
    );
  }
}