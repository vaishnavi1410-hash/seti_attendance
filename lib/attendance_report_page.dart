import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/attendance_record.dart';
import 'services/attendance_service.dart';
import 'services/pdf_export_service.dart';
import 'services/student_service.dart';
import 'models/student_model.dart';

class AttendanceReportPage extends StatefulWidget {
  final String studentId;
  final String courseName;

  const AttendanceReportPage({
    super.key,
    required this.studentId,
    required this.courseName,
  });

  @override
  State<AttendanceReportPage> createState() => _AttendanceReportPageState();
}

class _AttendanceReportPageState extends State<AttendanceReportPage> {
  final AttendanceService attendanceService = AttendanceService();
  final StudentService studentService = StudentService();
  Student? student;

  @override
  void initState() {
    super.initState();
    _loadStudentData();
  }

  Future<void> _loadStudentData() async {
    // In a real app, we might have a specific getStudent method. 
    // Here we'll listen to the stream or just fetch manually.
    final doc = await FirebaseFirestore.instance.collection('students').doc(widget.studentId).get();
    if (doc.exists) {
      setState(() {
        student = Student.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text("${widget.courseName} Report"),
        foregroundColor: Theme.of(context).primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            onPressed: student == null ? null : () async {
              final recordsSnapshot = await attendanceService.getStudentHistory(widget.studentId, widget.courseName).first;
              final paymentsSnapshot = await studentService.getPaymentsForStudent(widget.studentId).first;
              
              PdfExportService.exportStudentMonthlyReport(
                studentName: student!.name,
                rollNumber: student!.rollNumber,
                courseName: widget.courseName,
                batchName: student!.batchName,
                totalFees: student!.totalFees,
                remainingFees: student!.remainingFees,
                payments: paymentsSnapshot,
                records: recordsSnapshot,
                month: DateTime.now(),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<AttendanceRecord>>(
        stream: attendanceService.getStudentHistory(widget.studentId, widget.courseName),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = snapshot.data ?? [];
          
          return Column(
            children: [
              _buildStatsHeader(records),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader("Monthly Overview", Icons.calendar_month_rounded),
                      const SizedBox(height: 16),
                      _buildModernAttendanceGrid(records),
                      const SizedBox(height: 32),
                      _buildSectionHeader("Recent Records", Icons.history_rounded),
                      const SizedBox(height: 16),
                      _buildRecentRecordsList(records),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1A237E)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
        ),
      ],
    );
  }

  Widget _buildStatsHeader(List<AttendanceRecord> records) {
    int present = records.length;
    int absent = 0; // Simplified for demo
    double percentageValue = (present + absent) > 0 ? (present / (present + absent)) : 0.0;
    String percentage = "${(percentageValue * 100).toStringAsFixed(0)}%";

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatCard("Total", (present + absent).toString(), Colors.blue),
          _buildStatCard("Present", present.toString(), Colors.green),
          _buildStatCard("Attendance", percentage, const Color(0xFF1A237E)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildModernAttendanceGrid(List<AttendanceRecord> records) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstDayOfMonth = DateTime(now.year, now.month, 1).weekday; // 1 (Mon) to 7 (Sun)
    
    Map<int, bool> attendanceMap = {};
    for (var r in records) {
      DateTime dt = DateFormat("yyyy-MM-dd").parse(r.date);
      if (dt.year == now.year && dt.month == now.month) {
        attendanceMap[dt.day] = true;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('MMMM yyyy').format(now),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
              ),
              const Row(
                children: [
                  _LegendIndicator(Colors.green, "Present"),
                  SizedBox(width: 12),
                  _LegendIndicator(Color(0xFFF1F4FF), "Absent"),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: daysInMonth + (firstDayOfMonth - 1),
            itemBuilder: (context, index) {
              if (index < (firstDayOfMonth - 1)) return const SizedBox.shrink();
              
              int day = index - (firstDayOfMonth - 2);
              bool isPresent = attendanceMap[day] ?? false;
              bool isToday = day == now.day;
              
              return Container(
                decoration: BoxDecoration(
                  color: isPresent ? Colors.green : const Color(0xFFF1F4FF),
                  borderRadius: BorderRadius.circular(8),
                  border: isToday ? Border.all(color: const Color(0xFF1A237E), width: 2) : null,
                ),
                child: Center(
                  child: Text(
                    day.toString(),
                    style: TextStyle(
                      color: isPresent ? Colors.white : Colors.grey.shade600,
                      fontWeight: isPresent || isToday ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecentRecordsList(List<AttendanceRecord> records) {
    if (records.isEmpty) {
      return const Center(child: Text("No recent activity"));
    }
    
    // Sort records by date descending
    final sortedRecords = List<AttendanceRecord>.from(records)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sortedRecords.length.clamp(0, 5),
      itemBuilder: (context, index) {
        final record = sortedRecords[index];
        final date = DateFormat("yyyy-MM-dd").parse(record.date);
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    DateFormat('dd').format(date),
                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM dd').format(date),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "In: ${DateFormat('hh:mm a').format(record.inTime!)} | Out: ${record.outTime != null ? DateFormat('hh:mm a').format(record.outTime!) : '--:--'}",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
            ],
          ),
        );
      },
    );
  }
}

class _LegendIndicator extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendIndicator(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}
