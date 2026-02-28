import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'batches_page.dart';
import 'profile_page.dart';
import 'attendance_report_page.dart';
import 'apply_leave_page.dart';
import 'services/notification_service.dart';
import 'services/holiday_service.dart';
import 'add_holiday_page.dart';
import 'academic_calendar_page.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'manage_teachers_page.dart';
import 'manage_followups_page.dart';

class DashboardPage extends StatefulWidget {
  final bool isTeacher;
  final bool isAdmin;
  final String? studentId;
  final String? studentName;
  final String? studentCourse;
  final String? studentBatch;
  final String? studentEmail;
  final String? studentRollNumber;

  const DashboardPage({
    super.key,
    this.isTeacher = false,
    this.isAdmin = false,
    this.studentId,
    this.studentName,
    this.studentCourse,
    this.studentBatch,
    this.studentEmail,
    this.studentRollNumber,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final Map<String, IconData> courseIcons = {
    'Nursing': Icons.medical_services_outlined,
    'Computer Operator': Icons.computer_outlined,
    'Account Executive (Tally with GST)': Icons.account_balance_wallet_outlined,
    'OT Technician': Icons.personal_video_outlined,
    'Electrical Wireman (Electrician)': Icons.electrical_services_outlined,
  };

  final List<String> courses = const [
    'Nursing',
    'Computer Operator',
    'Account Executive (Tally with GST)',
    'OT Technician',
    'Electrical Wireman (Electrician)',
  ];

  @override
  void initState() {
    super.initState();
    if (!widget.isTeacher && widget.studentId != null) {
      _setupReminders();
      _listenForNewHolidays();
      _checkFeeReminder();
    }
  }

  bool _showFeeAlert = false;
  double _pendingAmount = 0.0;

  Future<void> _checkFeeReminder() async {
    if (widget.studentId == null) return;
    
    try {
      final doc = await FirebaseFirestore.instance.collection('students').doc(widget.studentId).get();
      if (!doc.exists) return;
      
      final data = doc.data() as Map<String, dynamic>;
      final double remaining = (data['remainingFees'] ?? 0.0).toDouble();
      final Timestamp? lastUpdate = data['lastFeeUpdate'] as Timestamp?;
      
      if (remaining > 0 && lastUpdate != null) {
        final updateDate = lastUpdate.toDate();
        // Calculate the anniversary date for the next month
        DateTime nextMonthDate = DateTime(updateDate.year, updateDate.month + 1, updateDate.day);
        
        // Handle month rollover (e.g., Jan 31 -> Feb 28/29)
        if (nextMonthDate.month > (updateDate.month % 12) + 1) {
          nextMonthDate = DateTime(updateDate.year, updateDate.month + 2, 0);
        }

        final now = DateTime.now();
        bool isAnniversaryPassed = now.isAfter(nextMonthDate) || 
            (now.year == nextMonthDate.year && now.month == nextMonthDate.month && now.day == nextMonthDate.day);
        
        if (isAnniversaryPassed) {
          setState(() {
            _showFeeAlert = true;
            _pendingAmount = remaining;
          });
          
          // Trigger local notification
          NotificationService().showFeeReminder(
            studentName: widget.studentName ?? "Student",
            amount: remaining,
          );
        }
      }
    } catch (e) {
      debugPrint("Error checking fee reminder: $e");
    }
  }

  void _listenForNewHolidays() {
    HolidayService().getRecentHolidaysStream().listen((holidays) {
      if (holidays.isNotEmpty) {
        final latest = holidays.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
        NotificationService().flutterLocalNotificationsPlugin.show(
          id: 999,
          title: "New Holiday: ${latest.title}",
          body: "A new academic event has been added. Check the calendar!",
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'holidays', 'Holidays',
              channelDescription: 'Notifications for academic holidays',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
        );
      }
    });
  }

  Future<void> _setupReminders() async {
    if (widget.studentBatch == null || widget.studentCourse == null) return;
    
    try {
      // Fetch the actual batch document to get the correct time field
      final querySnapshot = await FirebaseFirestore.instance
          .collection('batches')
          .where('courseName', isEqualTo: widget.studentCourse)
          .where('name', isEqualTo: widget.studentBatch)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return;
      
      final batchData = querySnapshot.docs.first.data();
      final String? batchTime = batchData['time'];
      if (batchTime == null) return;

      // batchTime format: "1:30 PM - 3:30 PM"
      final timePart = batchTime.split('-').first.trim();
      
      // Normalize: replace Narrow Non-Breaking Space and other variants
      final normalizedTime = timePart.replaceAll('\u202F', ' ').replaceAll('\u00A0', ' ').trim();
      
      final components = normalizedTime.split(' ');
      if (components.length < 2) return;
      
      final hourMin = components[0].split(':');
      if (hourMin.length < 2) return;
      
      int hour = int.parse(hourMin[0]);
      int minute = int.parse(hourMin[1]);
      final isPm = components[1].toUpperCase().contains('PM');
      
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      
      NotificationService().scheduleBatchReminder(
        id: 0,
        title: "Attendance Reminder",
        body: "Your batch starts in 15 minutes. Don't forget to mark your attendance!",
        hour: hour,
        minute: minute,
      );
    } catch (e) {
      debugPrint("Error scheduling reminder: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayCourses = widget.isTeacher || widget.studentCourse == null
        ? courses
        : courses.where((c) => c == widget.studentCourse).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: widget.isTeacher ? 200.0 : 280.0,
            floating: false,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: Theme.of(context).primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).primaryColor,
                      const Color(0xFF4A148C),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/logo.png',
                              width: 36,
                              height: 36,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.school, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Hello, ${widget.studentName != null ? widget.studentName!.split(' ').first : 'User'}!",
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    widget.isAdmin ? "System Administrator" : (widget.isTeacher ? "Faculty Member" : (widget.studentRollNumber ?? "Student")),
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          _buildProfileActions(),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (!widget.isTeacher && widget.studentCourse != null)
                        _buildQuickStats(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_showFeeAlert)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            "Monthly Fee Payment Reminder",
                            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                          onPressed: () => setState(() => _showFeeAlert = false),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 36, bottom: 8),
                      child: Text(
                        "It's been a month since your last fee update. Your pending balance is INR ${_pendingAmount.toStringAsFixed(0)}. Should it be paid now?",
                        style: TextStyle(fontSize: 13, color: Colors.red.shade900),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => setState(() => _showFeeAlert = false),
                          child: const Text("NO", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _showPaymentChoiceDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text("YES", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Text(
                widget.isTeacher ? "Manage Courses" : "Your Course",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            sliver: displayCourses.length == 1
                ? SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: _buildCourseCard(displayCourses[0]),
                      ),
                    ),
                  )
                : SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.1,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildCourseCard(displayCourses[index]),
                      childCount: displayCourses.length,
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  if (!widget.isTeacher && widget.studentCourse != null) ...[
                    _buildActionButton(
                      context,
                      "View Attendance Report",
                      Icons.assessment_rounded,
                      Colors.blue.shade700,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AttendanceReportPage(
                            studentId: widget.studentId ?? '',
                            courseName: widget.studentCourse ?? '',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      context,
                      "Apply For Leave",
                      Icons.note_add_rounded,
                      Colors.orange.shade800,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ApplyLeavePage(
                            studentId: widget.studentId ?? '',
                            studentName: widget.studentName ?? '',
                            courseName: widget.studentCourse ?? '',
                            batchName: widget.studentBatch ?? '',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      context,
                      "My Fee Installments",
                      Icons.history_edu_rounded,
                      Colors.teal.shade700,
                      () => _showStudentPayments(context),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _buildActionButton(
                    context,
                    "Academic Calendar",
                    Icons.calendar_month_rounded,
                    Colors.purple.shade700,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AcademicCalendarPage(),
                      ),
                    ),
                  ),
                  if (widget.isTeacher) ...[
                    const SizedBox(height: 12),
                    _buildActionButton(
                      context,
                      "Post New Holiday",
                      Icons.add_alert_rounded,
                      Colors.red.shade700,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddHolidayPage(adminId: widget.studentId),
                        ),
                      ),
                    ),
                    if (widget.isAdmin) ...[
                      const SizedBox(height: 12),
                      _buildActionButton(
                        context,
                        "Call Follow-ups",
                        Icons.contact_phone_rounded,
                        Colors.indigo.shade700,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManageFollowupsPage(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildActionButton(
                        context,
                        "Manage Teachers",
                        Icons.supervisor_account_rounded,
                        Colors.teal.shade700,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManageTeachersPage(),
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileActions() {
    return Row(
      children: [
        if (!widget.isTeacher)
          _buildCircleAction(
            Icons.person_outline,
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilePage(
                  name: widget.studentName ?? '',
                  email: widget.studentEmail ?? '',
                  rollNumber: widget.studentRollNumber ?? '',
                  courseName: widget.studentCourse ?? '',
                  batchName: widget.studentBatch ?? '',
                ),
              ),
            ),
          ),
        const SizedBox(width: 8),
        _buildCircleAction(
          Icons.power_settings_new_rounded,
          () async {
            NotificationService().cancelAll();
            final prefs = await SharedPreferences.getInstance();
            await prefs.clear();
            if (mounted) Navigator.pushReplacementNamed(context, '/');
          },
          isLogout: true,
        ),
      ],
    );
  }

  Widget _buildCircleAction(IconData icon, VoidCallback onTap, {bool isLogout = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildQuickStats() {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('students').doc(widget.studentId).get(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final remaining = (data?['remainingFees'] ?? 0.0).toDouble();
        final total = (data?['totalFees'] ?? 0.0).toDouble();
        final paid = total > 0 ? (total - remaining) : 0.0;
        final percentage = total > 0 ? (paid / total) : 0.0;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildStatBubble("Paid Fees", "INR ${paid.toStringAsFixed(0)}", Icons.account_balance_wallet_rounded),
              const SizedBox(width: 12),
              _buildStatBubble("Pending", "INR ${remaining.toStringAsFixed(0)}", Icons.pending_actions_rounded),
              const SizedBox(width: 12),
              _buildStatBubble("Payment Progress", "${(percentage * 100).toInt()}%", Icons.donut_large_rounded),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatBubble(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.amber, size: 16),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10)),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(String course) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BatchesPage(
            courseName: course,
            isTeacher: widget.isTeacher,
            studentId: widget.studentId,
            studentName: widget.studentName,
            studentRollNumber: widget.studentRollNumber,
            studentBatch: widget.studentBatch,
          ),
        ),
      ),
      child: AspectRatio(
        aspectRatio: 1.1,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  courseIcons[course] ?? Icons.book_outlined,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  course,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1A237E)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 15),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
          ],
        ),
      ),
    );
  }

  void _showPaymentChoiceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Payment Option"),
        content: const Text("How would you like to pay your fees?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showQrPaymentDialog(context);
            },
            child: const Text("ONLINE (QR CODE)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Please visit the office to pay your fees in person.")),
              );
            },
            child: const Text("AT OFFICE", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
          ),
        ],
      ),
    );
  }

  void _showQrPaymentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Scan to Pay Fees",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
            ),
            const SizedBox(height: 8),
            Text(
              "Amount: INR ${_pendingAmount.toStringAsFixed(0)}",
              style: TextStyle(fontSize: 16, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/qr_image.png', // Updated to match user's filename
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_2_rounded, size: 100, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      const Text("QR Code Placeholder", style: TextStyle(color: Colors.grey)),
                      const Text("(Replace assets/qr_code.png)", style: TextStyle(color: Colors.grey, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Follow these steps:",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            const Text(
              "1. Scan the QR code with any UPI app\n2. Complete the payment\n3. Click 'Payment Done' to notify admin",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Thank you! Admin will verify and update your records soon."),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A237E),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text("PAYMENT DONE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  void _showStudentPayments(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("My Payment History"),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('payments')
                  .where('studentId', isEqualTo: widget.studentId)
                  .orderBy('date', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text("No installments recorded yet."));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final amount = (data['amount'] ?? 0.0).toDouble();
                    final date = (data['date'] as Timestamp).toDate();
                    final method = data['paymentMethod'] ?? 'N/A';
                    
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Colors.teal,
                        child: Icon(Icons.currency_rupee_rounded, color: Colors.white, size: 16),
                      ),
                      title: Text("INR ${amount.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${date.day}/${date.month}/${date.year} • $method"),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }
}
