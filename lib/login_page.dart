import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dashboard_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveSession({
    required String role,
    String? id,
    String? name,
    String? email,
    String? rollNumber,
    String? courseName,
    String? batchName,
    bool isAdmin = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userRole', role);
    if (id != null) await prefs.setString('studentId', id);
    if (name != null) await prefs.setString('studentName', name);
    if (email != null) await prefs.setString('studentEmail', email);
    if (rollNumber != null) await prefs.setString('studentRollNumber', rollNumber);
    if (courseName != null) await prefs.setString('studentCourse', courseName);
    if (batchName != null) await prefs.setString('studentBatch', batchName);
    await prefs.setBool('isAdmin', isAdmin);
  }

  void loginUser() async {
    if (_isLoading) return;

    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    String email = emailController.text.trim();
    String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text("Please enter email & password")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Check for Admin Credentials
      final QuerySnapshot adminResult = await FirebaseFirestore.instance
          .collection('admins')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (adminResult.docs.isNotEmpty) {
        await _saveSession(role: 'admin', name: 'Admin', email: email, isAdmin: true);
        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (context) => const DashboardPage(isTeacher: true, isAdmin: true, studentName: 'Admin'),
          ),
        );
        return;
      }

      // Check for Teacher Credentials
      final QuerySnapshot teacherResult = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (teacherResult.docs.isNotEmpty) {
        final teacherData = teacherResult.docs.first.data() as Map<String, dynamic>;
        final bool isAdmin = teacherData['isAdmin'] ?? false;
        final String teacherId = teacherResult.docs.first.id;
        final String teacherName = teacherData['name'] ?? 'Teacher';

        await _saveSession(
          role: 'teacher',
          id: teacherId,
          name: teacherName,
          email: email,
          isAdmin: isAdmin,
        );

        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (context) => DashboardPage(
              isTeacher: true,
              isAdmin: isAdmin,
              studentId: teacherId,
              studentName: teacherName,
              studentEmail: email,
            ),
          ),
        );
        return;
      }

      // Check for Student Credentials
      final QuerySnapshot studentResult = await FirebaseFirestore.instance
          .collection('students')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (studentResult.docs.isNotEmpty) {
        final studentData = studentResult.docs.first.data() as Map<String, dynamic>;
        final String studentId = studentResult.docs.first.id;
        final String studentName = studentData['name'] ?? '';
        final String courseName = studentData['courseName'] ?? '';
        final String batchName = studentData['batchName'] ?? '';
        final String rollNumber = studentData['rollNumber'] ?? '';

        await _saveSession(
          role: 'student',
          id: studentId,
          name: studentName,
          email: email,
          rollNumber: rollNumber,
          courseName: courseName,
          batchName: batchName,
        );

        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (context) => DashboardPage(
              isTeacher: false,
              studentId: studentId,
              studentName: studentName,
              studentCourse: courseName,
              studentBatch: batchName,
              studentEmail: email,
              studentRollNumber: rollNumber,
            ),
          ),
        );
      } else {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text("Invalid email or password")),
        );
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A237E), // Deep Blue
              Color(0xFF4A148C), // Deep Purple
              Color(0xFF880E4F), // Maroon/Wine
            ],
          ),
        ),
        child: Stack(
          children: [
            // Decorative Circles
            Positioned(
              top: -50,
              right: -50,
              child: _buildDecorativeCircle(150, Colors.white.withAlpha(25)),
            ),
            Positioned(
              bottom: -80,
              left: -80,
              child: _buildDecorativeCircle(200, Colors.white.withAlpha(25)),
            ),
            
            // Main Content
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // App Logo/Icon
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: Colors.white.withAlpha(50),
                            border: Border.all(color: Colors.white.withAlpha(100), width: 2),
                          ),
                          child: Image.asset(
                            'assets/logo.png',
                            width: 70,
                            height: 70,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.school_rounded,
                              size: 60,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          "Welcome Back",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Sign in to access your attendance",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withAlpha(200),
                          ),
                        ),
                        const SizedBox(height: 40),
                        
                        // Login Card (Glassmorphism)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(30),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.white.withAlpha(50), width: 1.5),
                              ),
                              child: Column(
                                children: [
                                  _buildTextField(
                                    controller: emailController,
                                    label: "Email Address",
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                  const SizedBox(height: 20),
                                  _buildTextField(
                                    controller: passwordController,
                                    label: "Password",
                                    icon: Icons.lock_outline,
                                    isPassword: true,
                                    obscureText: _obscurePassword,
                                    onToggleVisibility: () {
                                      setState(() => _obscurePassword = !_obscurePassword);
                                    },
                                  ),
                                  const SizedBox(height: 32),
                                  
                                  // Login Button
                                  SizedBox(
                                    width: double.infinity,
                                    height: 55,
                                    child: ElevatedButton(
                                      onPressed: loginUser,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: const Color(0xFF4A148C),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(15),
                                        ),
                                        elevation: 5,
                                        shadowColor: Colors.black45,
                                      ),
                                      child: _isLoading
                                          ? const SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 3,
                                                color: Color(0xFF4A148C),
                                              ),
                                            )
                                          : const Text(
                                              "LOGIN",
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 1.5,
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        
                        // Footer
                        Text(
                          "© 2026 SETI Attendance System",
                          style: TextStyle(
                            color: Colors.white.withAlpha(150),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withAlpha(200)),
        prefixIcon: Icon(icon, color: Colors.white.withAlpha(200)),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.white.withAlpha(200),
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.white.withAlpha(100)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.white, width: 2),
        ),
        filled: true,
        fillColor: Colors.white.withAlpha(20),
      ),
    );
  }

  Widget _buildDecorativeCircle(double radius, Color color) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
