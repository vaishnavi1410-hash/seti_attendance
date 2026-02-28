import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/attendance_service.dart';
import 'services/student_service.dart';
import 'services/pdf_export_service.dart';
import 'services/leave_service.dart';
import 'services/batch_service.dart';
import 'models/attendance_record.dart';
import 'models/student_model.dart';
import 'models/batch_model.dart';
import 'models/leave_model.dart';
import 'models/payment_record.dart';
import 'models/batch_session.dart';

class TeacherAttendancePage extends StatefulWidget {
  final String courseName;
  final String batchName;

  const TeacherAttendancePage({
    super.key,
    required this.courseName,
    required this.batchName,
  });

  @override
  State<TeacherAttendancePage> createState() => _TeacherAttendancePageState();
}

class _TeacherAttendancePageState extends State<TeacherAttendancePage> {
  final AttendanceService _attendanceService = AttendanceService();
  final StudentService _studentService = StudentService();
  final LeaveService _leaveService = LeaveService();
  final BatchService _batchService = BatchService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _currentTopic = "No topic set for today";
  bool _isExporting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.batchName, style: const TextStyle(fontSize: 18)),
            Text(widget.courseName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.grey)),
          ],
        ),
      ),
      body: StreamBuilder<List<Student>>(
        stream: _studentService.getStudents(widget.courseName, widget.batchName),
        builder: (context, studentSnapshot) {
          if (studentSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final students = studentSnapshot.data ?? [];
          if (students.isEmpty) {
            return _buildEmptyState();
          }

          return StreamBuilder<List<AttendanceRecord>>(
            stream: _attendanceService.getAttendanceForBatch(widget.batchName),
            builder: (context, attendanceSnapshot) {
              if (attendanceSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final attendanceList = attendanceSnapshot.data ?? [];
              final filteredStudents = students.where((s) => s.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

              return Column(
                children: [
                  _buildSummarySection(students.length, attendanceList.length),
                  _buildTopicSection(),
                  _buildSearchSection(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Row(
                      children: [
                        const Text(
                          "Student List",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                        ),
                        const Spacer(),
                        Text(
                          "${filteredStudents.length} Students Showing",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filteredStudents.isEmpty
                      ? const Center(child: Text("No matching students found"))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: filteredStudents.length,
                          itemBuilder: (context, index) {
                            final student = filteredStudents[index];
                            AttendanceRecord? record;
                            try {
                              record = attendanceList.firstWhere((r) => r.studentId == student.id);
                            } catch (e) {
                              record = null;
                            }
                            return _buildElegantStudentCard(student, record);
                          },
                        ),
                  ),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).primaryColor,
        onPressed: _showAddStudentDialog,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Student", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_add_rounded, size: 60, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          const Text("No students found", style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildSummarySection(int total, int present) {
    int absent = total - present;
    double percentage = total > 0 ? (present / total) : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard("Total", total.toString(), Icons.people_outline, Colors.indigo),
              const SizedBox(width: 12),
              _buildStatCard("Present", present.toString(), Icons.check_circle_outline, Colors.green),
              const SizedBox(width: 12),
              _buildStatCard("Absent", absent.toString(), Icons.highlight_off_rounded, Colors.red),
            ],
          ),
          const SizedBox(height: 20),
          _buildHealthBar(percentage),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 16),
          _buildReportActions(),
        ],
      ),
    );
  }

  Widget _buildReportActions() {
    return _buildReportButton(
      label: "Generate Monthly Batch Report",
      icon: Icons.calendar_month_rounded,
      color: Colors.indigo,
      isLoading: _isExporting,
      onTap: _isExporting ? null : _handleMonthlyExport,
    );
  }

  Widget _buildReportButton({
    required String label,
    required IconData icon,
    required Color color,
    bool isLoading = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: onTap == null ? Colors.grey.shade100 : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: onTap == null ? Colors.grey.shade300 : color.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            else
              Icon(icon, size: 18, color: onTap == null ? Colors.grey : color),
            const SizedBox(width: 8),
            Text(
              _isExporting && onTap == null ? "Busy..." : label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: onTap == null ? Colors.grey : color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDailyExport(List<AttendanceRecord> records) async {
    setState(() => _isExporting = true);
    try {
      await PdfExportService.exportAttendanceReport(
        courseName: widget.courseName,
        batchName: widget.batchName,
        date: DateTime.now(),
        records: records,
        topicName: _currentTopic,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Daily report generated successfully")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _handleMonthlyExport() async {
    setState(() => _isExporting = true);
    try {
      final now = DateTime.now();
      
      // 1. Fetch Batch for start time
      final batch = await _batchService.getBatchByName(widget.courseName, widget.batchName);
      final batchStartTime = batch?.time.split('-').first.trim() ?? "9:00 AM";

      // 2. Fetch all students
      final students = await _studentService.getStudentsByBatch(widget.courseName, widget.batchName);
      if (students.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No students in this batch")));
        return;
      }

      // 3. Fetch all attendance records for the month
      final records = await _attendanceService.getBatchMonthlyAttendance(widget.batchName, now);

      // 4. Fetch all leaves for the batch
      final leaves = await _leaveService.getBatchMonthlyLeaves(widget.batchName, now);

      // 5. Fetch all payments for all students
      Map<String, List<PaymentRecord>> studentPayments = {};
      for (var s in students) {
        final payments = await _studentService.getPaymentsForStudent(s.id).first;
        studentPayments[s.id] = payments;
      }

      await PdfExportService.exportDetailedBatchMonthlyReport(
        courseName: widget.courseName,
        batchName: widget.batchName,
        batchStartTime: batchStartTime,
        month: now,
        students: students,
        allRecords: records,
        allLeaves: leaves,
        studentPayments: studentPayments,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Detailed monthly batch report generated successfully")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _handlePerStudentExport(Student student) async {
    setState(() => _isExporting = true);
    try {
      final now = DateTime.now();
      
      // 1. Batch info
      final batch = await _batchService.getBatchByName(widget.courseName, widget.batchName);
      final batchStartTime = batch?.time.split('-').first.trim() ?? "9:00 AM";

      // 2. Attendance & Leaves for this student
      final records = await _attendanceService.getBatchMonthlyAttendance(widget.batchName, now);
      final studentRecords = records.where((r) => r.studentId == student.id).toList();

      final leaves = await _leaveService.getBatchMonthlyLeaves(widget.batchName, now);
      final studentLeaves = leaves.where((l) => l.studentId == student.id).toList();

      // 3. Payments
      final payments = await _studentService.getPaymentsForStudent(student.id).first;

      await PdfExportService.exportDetailedStudentMonthlyReport(
        student: student,
        month: now,
        batchStartTime: batchStartTime,
        records: studentRecords,
        leaves: studentLeaves,
        payments: payments,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Report for ${student.name} generated successfully")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Widget _buildTopicSection() {
    return StreamBuilder<BatchSession?>(
      stream: _attendanceService.getBatchSessionStream(widget.courseName, widget.batchName),
      builder: (context, snapshot) {
        final session = snapshot.data;
        final topic = session?.topicName ?? "N/A";
        
        // Update local state for PDF export
        if (session != null) {
          _currentTopic = session.topicName;
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.indigo.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.indigo.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
                  ],
                ),
                child: const Icon(Icons.lightbulb_outline_rounded, color: Colors.orange, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Topic of the Day", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.indigo)),
                    Text(
                      topic,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_note_rounded, color: Colors.indigo),
                onPressed: () => _showTopicDialog(topic == "N/A" ? "" : topic),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTopicDialog(String currentTopic) {
    final topicController = TextEditingController(text: currentTopic);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Session Topic", style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: topicController,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: "Enter today's topic...",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (topicController.text.isNotEmpty) {
                await _attendanceService.updateBatchTopic(
                  courseName: widget.courseName,
                  batchName: widget.batchName,
                  topicName: topicController.text.trim(),
                );
                Navigator.pop(context);
              }
            },
            child: const Text("Update Topic"),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthBar(double percentage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Attendance Rate", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            Text("${(percentage * 100).toInt()}%", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.indigo.withOpacity(0.1),
            color: percentage > 0.7 ? Colors.green : (percentage > 0.4 ? Colors.orange : Colors.red),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          hintText: "Search students...",
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildElegantStudentCard(Student student, AttendanceRecord? record) {
    final bool isPresent = record != null && record.inTime != null;
    final bool isCompleted = record != null && record.outTime != null;

    Color statusColor = Colors.grey.shade400;
    String statusLabel = "ABSENT";
    
    if (isCompleted) {
      statusColor = Colors.blue.shade600;
      statusLabel = "COMPLETED";
    } else if (isPresent) {
      statusColor = Colors.green.shade600;
      statusLabel = "PRESENT";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: isPresent ? () => _showStudentFeedbackDetails(student, record!) : null,
        onLongPress: () => _showFeeManagementMenu(student),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              student.rollNumber,
              style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A237E)),
        ),
        subtitle: isPresent 
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                "In: ${DateFormat('hh:mm a').format(record.inTime!)}${isCompleted ? ' | Out: ${DateFormat('hh:mm a').format(record.outTime!)}' : ''}",
                style: const TextStyle(fontSize: 12),
              ),
            )
          : const Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text("Not marked yet", style: TextStyle(fontSize: 12, color: Colors.grey)),
            ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: statusColor.withOpacity(0.3)),
          ),
          child: Text(
            statusLabel,
            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10),
          ),
        ),
      ),
    );
  }

  void _showAddStudentDialog() {
    final nameController = TextEditingController();
    final rollNumberController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final defaultFee = _getDefaultFee(widget.courseName);
    final remainingFeesController = TextEditingController(text: defaultFee > 0 ? defaultFee.toStringAsFixed(0) : "0.0");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Add New Student", style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Enter student details to register them in this batch.", style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 20),
                _buildDialogField(nameController, "Student Name", Icons.person_outline),
                const SizedBox(height: 12),
                _buildDialogField(rollNumberController, "Roll Number", Icons.tag),
                const SizedBox(height: 12),
                _buildDialogField(emailController, "Email Address", Icons.email_outlined),
                const SizedBox(height: 12),
                _buildDialogField(passwordController, "Password", Icons.lock_outline, isPassword: true),
                const SizedBox(height: 12),
                _buildDialogField(remainingFeesController, "Remaining Fees", Icons.account_balance_outlined),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final name = nameController.text.trim();
                final rollNumber = rollNumberController.text.trim();
                final email = emailController.text.trim();
                final password = passwordController.text.trim();
                final remainingFees = double.tryParse(remainingFeesController.text.trim()) ?? 0.0;

                if (name.isNotEmpty && rollNumber.isNotEmpty && email.isNotEmpty && password.isNotEmpty) {
                  final newStudent = Student(
                    id: '', 
                    name: name,
                    rollNumber: rollNumber,
                    batchName: widget.batchName,
                    courseName: widget.courseName,
                    email: email,
                    password: password,
                    remainingFees: remainingFees,
                    totalFees: defaultFee > 0 ? defaultFee : remainingFees,
                    lastFeeUpdate: DateTime.now(),
                  );

                  try {
                    await _studentService.addStudent(newStudent);
                    navigator.pop();
                    scaffoldMessenger.showSnackBar(const SnackBar(content: Text("Student registered successfully!")));
                  } catch (e) {
                    scaffoldMessenger.showSnackBar(SnackBar(content: Text("Error: $e")));
                  }
                }
              },
              child: const Text("Register"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogField(TextEditingController controller, String label, IconData icon, {bool isPassword = false}) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  void _showStudentFeedbackDetails(Student student, AttendanceRecord record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.feedback_outlined, color: Colors.indigo),
            const SizedBox(width: 12),
            Expanded(child: Text("${student.name}'s Feedback", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFeedbackItem("As Reported by Student:", "", isHeader: true),
              const Divider(),
              _buildFeedbackItem("Faculty In-Time", record.facultyInTime ?? "N/A"),
              _buildFeedbackItem("Faculty Out-Time", record.facultyOutTime ?? "N/A"),
              _buildFeedbackItem("Topic Covered", record.sessionTopic ?? "N/A"),
              _buildFeedbackItem("Faculty Cooperation", record.facultyCooperation ?? "N/A"),
              _buildFeedbackItem("Topic Explanation", record.topicExplanation ?? "N/A"),
              _buildFeedbackItem("Topic Notes", record.topicNotes ?? "N/A"),
              const SizedBox(height: 12),
              _buildFeedbackItem("Compliance Checks:", "", isHeader: true),
              const Divider(),
              _buildComplianceItem("Following Dress Code", record.dressCodeCompliance),
              _buildComplianceItem("Wearing ID Card", record.idCardCompliance),
              _buildComplianceItem("Mobile Used in Class", record.mobileUsageCompliance),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }

  Widget _buildFeedbackItem(String label, String value, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: isHeader ? Colors.indigo : Colors.grey, fontWeight: isHeader ? FontWeight.bold : FontWeight.normal)),
          if (value.isNotEmpty)
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1A237E))),
        ],
      ),
    );
  }

  Widget _buildComplianceItem(String label, bool? compliance) {
    bool isMobileCheck = label.contains("Mobile");
    bool ok = compliance ?? false;
    // For mobile used, true is bad. For others, true is good.
    bool positive = isMobileCheck ? !ok : ok;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Icon(
            positive ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: positive ? Colors.green : Colors.red,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 14)))).toList(),
      onChanged: onChanged,
    );
  }

  void _showFeeManagementMenu(Student student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Manage Fees: ${student.name}",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add_card_rounded, color: Colors.green),
                title: const Text("Record Installment"),
                onTap: () {
                  Navigator.pop(context);
                  _showPaymentDialog(student);
                },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded, color: Colors.indigo),
                title: const Text("Payment History"),
                onTap: () {
                  Navigator.pop(context);
                  _showPaymentHistoryDialog(student);
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
                title: const Text("Download Monthly Report"),
                onTap: _isExporting ? null : () {
                  Navigator.pop(context);
                  _handlePerStudentExport(student);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showPaymentDialog(Student student) {
    final amountController = TextEditingController();
    final remarksController = TextEditingController();
    String method = 'Cash';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text("New Installment: ${student.name}"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Current Balance: INR ${student.remainingFees.toStringAsFixed(2)}", 
                         style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildDialogField(amountController, "Amount (INR)", Icons.currency_rupee_rounded),
                    const SizedBox(height: 12),
                    _buildDropdown("Payment Method", method, ['Cash', 'UPI', 'Bank Transfer', 'Cheque'], (val) {
                      setDialogState(() => method = val!);
                    }),
                    const SizedBox(height: 12),
                    _buildDialogField(remarksController, "Remarks (Optional)", Icons.note_rounded),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text.trim());
                    if (amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a valid amount")));
                      return;
                    }

                    final nav = Navigator.of(context);
                    final sm = ScaffoldMessenger.of(context);

                    try {
                      await _studentService.addPayment(
                        studentId: student.id,
                        amount: amount,
                        method: method,
                        remarks: remarksController.text.trim(),
                      );
                      nav.pop();
                      sm.showSnackBar(const SnackBar(content: Text("Payment recorded successfully!")));
                    } catch (e) {
                      sm.showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text("Save Payment"),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showPaymentHistoryDialog(Student student) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Payment History: ${student.name}"),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: StreamBuilder<List<PaymentRecord>>(
              stream: _studentService.getPaymentsForStudent(student.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final payments = snapshot.data ?? [];
                if (payments.isEmpty) {
                  return const Center(child: Text("No payments recorded yet."));
                }
                return ListView.builder(
                  itemCount: payments.length,
                  itemBuilder: (context, index) {
                    final payment = payments[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.currency_rupee_rounded, color: Colors.white, size: 16)),
                      title: Text("INR ${payment.amount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${DateFormat('dd MMM yyyy').format(payment.date)} • ${payment.paymentMethod}"),
                      trailing: payment.remarks.isNotEmpty 
                        ? IconButton(icon: const Icon(Icons.info_outline, size: 18), onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Remark: ${payment.remarks}")));
                          })
                        : null,
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
          ],
        );
      },
    );
  }

  double _getDefaultFee(String courseName) {
    final name = courseName.toLowerCase();
    if (name.contains('computer operator')) return 15000.0;
    if (name.contains('account executive')) return 10000.0;
    if (name.contains('nursing care')) return 20000.0;
    if (name.contains('o.t technician')) return 20000.0;
    if (name.contains('electrical wireman')) return 15000.0;
    return 0.0;
  }
}
