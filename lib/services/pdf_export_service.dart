import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import '../models/attendance_record.dart';
import '../models/student_model.dart';
import '../models/leave_model.dart';
import '../models/payment_record.dart';

class PdfExportService {
  static Future<void> exportAttendanceReport({
    required String courseName,
    required String batchName,
    required DateTime date,
    required List<AttendanceRecord> records,
    String? topicName,
  }) async {
    final pdf = pw.Document();
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final displayDate = DateFormat('EEEE, MMM d, yyyy').format(date);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Attendance Report',
                      style: pw.TextStyle(
                          fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  pw.Text('Course: $courseName',
                      style: const pw.TextStyle(fontSize: 14)),
                  pw.Text('Batch: $batchName',
                      style: const pw.TextStyle(fontSize: 14)),
                  pw.Text('Date: $displayDate',
                      style: const pw.TextStyle(fontSize: 14)),
                  if (topicName != null && topicName != "N/A")
                    pw.Text('Topic: $topicName',
                        style: pw.TextStyle(
                            fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['Roll No', 'Student Name', 'In Time', 'Out Time', 'Status'],
              data: records.map((record) {
                return [
                  record.studentRollNumber ?? 'N/A',
                  record.studentName,
                  record.inTime != null
                      ? DateFormat('hh:mm a').format(record.inTime!)
                      : '-',
                  record.outTime != null
                      ? DateFormat('hh:mm a').format(record.outTime!)
                      : '-',
                  record.isPresent ? 'Present' : 'Absent',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey),
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.center,
                4: pw.Alignment.center,
              },
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Total Students: ${records.length}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Present: ${records.where((r) => r.isPresent).length}',
              style: pw.TextStyle(color: PdfColors.green),
            ),
            pw.Text(
              'Absent: ${records.where((r) => !r.isPresent).length}',
              style: pw.TextStyle(color: PdfColors.red),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'attendance_${batchName}_$dateStr.pdf',
    );
  }

  static Future<void> exportStudentMonthlyReport({
    required String studentName,
    required String rollNumber,
    required String courseName,
    required String batchName,
    required double remainingFees,
    required double totalFees,
    required List<dynamic> payments,
    required List<AttendanceRecord> records,
    required DateTime month,
  }) async {
    final pdf = pw.Document();
    final monthStr = DateFormat('MMMM yyyy').format(month);
    final fileNameDate = DateFormat('MMM_yyyy').format(month);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Student Monthly Attendance Report',
                          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Month: $monthStr', style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(studentName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Roll No: $rollNumber', style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildHeaderStat('Course', courseName),
                  _buildHeaderStat('Batch', batchName),
                  _buildHeaderStat('Total Fees', 'INR ${totalFees.toStringAsFixed(0)}'),
                  _buildHeaderStat('Paid', 'INR ${(totalFees - remainingFees).toStringAsFixed(0)}', color: PdfColors.green),
                  _buildHeaderStat('Remaining', 'INR ${remainingFees.toStringAsFixed(0)}', color: PdfColors.red),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'In Time', 'Out Time', 'Remark / Topic'],
              data: records.map((record) {
                return [
                  record.date,
                  record.inTime != null ? DateFormat('hh:mm a').format(record.inTime!) : '-',
                  record.outTime != null ? DateFormat('hh:mm a').format(record.outTime!) : '-',
                  record.sessionTopic ?? '-',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
              cellHeight: 25,
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
                3: pw.Alignment.centerLeft,
              },
            ),
            pw.SizedBox(height: 30),
            pw.Header(level: 1, text: 'Fee Payment Installments'),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Amount', 'Method', 'Remark'],
              data: payments.map((p) {
                final date = (p.date as DateTime);
                return [
                  DateFormat('dd-MM-yyyy').format(date),
                  'INR ${p.amount.toStringAsFixed(0)}',
                  p.paymentMethod,
                  p.remarks.isNotEmpty ? p.remarks : '-',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
              cellHeight: 25,
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
                3: pw.Alignment.centerLeft,
              },
            ),
            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Days Present: ${records.length}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('Generated on: ${DateFormat('dd-MM-yyyy').format(DateTime.now())}',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
              ],
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Report_${studentName}_$fileNameDate.pdf',
    );
  }

  static Future<void> exportBatchMonthlyReport({
    required String courseName,
    required String batchName,
    required List<AttendanceRecord> records,
    required DateTime month,
  }) async {
    final pdf = pw.Document();
    final monthStr = DateFormat('MMMM yyyy').format(month);
    final dateStr = DateFormat('MMM_yyyy').format(month);

    // Group records by student
    Map<String, List<AttendanceRecord>> studentRecords = {};
    for (var r in records) {
      if (!studentRecords.containsKey(r.studentName)) {
        studentRecords[r.studentName] = [];
      }
      studentRecords[r.studentName]!.add(r);
    }

    final sortedStudentNames = studentRecords.keys.toList()..sort();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Batch Monthly Attendance Report',
                          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Course: $courseName', style: const pw.TextStyle(fontSize: 12)),
                      pw.Text('Batch: $batchName', style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Month: $monthStr', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Total Students: ${sortedStudentNames.length}', style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['Roll No', 'Student Name', 'Days Present', 'Attendance %', 'Last Remark'],
              data: sortedStudentNames.map((name) {
                final studentAttendance = studentRecords[name]!;
                final rollNo = studentAttendance.first.studentRollNumber ?? 'N/A';
                final presentCount = studentAttendance.length;
                // Assuming ~25 working days if we don't have total days context
                final percentage = (presentCount / 25 * 100).toStringAsFixed(0) + '%'; 
                
                // Get most recent session topic as last remark if exists
                final lastRecord = studentAttendance.reduce((a, b) => a.date.compareTo(b.date) > 0 ? a : b);
                final lastRemark = lastRecord.sessionTopic ?? '-';

                return [
                  rollNo,
                  name,
                  presentCount.toString(),
                  percentage,
                  lastRemark,
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
              cellHeight: 25,
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.center,
                4: pw.Alignment.centerLeft,
              },
            ),
            pw.SizedBox(height: 20),
            pw.Footer(
              trailing: pw.Text('Report Generated on: ${DateFormat('dd-MM-yyyy').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Batch_Report_${batchName}_$dateStr.pdf',
    );
  }

  static Future<void> exportDetailedBatchMonthlyReport({
    required String courseName,
    required String batchName,
    required String batchStartTime,
    required DateTime month,
    required List<Student> students,
    required List<AttendanceRecord> allRecords,
    required List<LeaveRequest> allLeaves,
    required Map<String, List<PaymentRecord>> studentPayments,
  }) async {
    final pdf = pw.Document();
    final monthStr = DateFormat('MMMM yyyy').format(month);
    
    // --- Add Executive Summary Page ---
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          final totalStudents = students.length;
          final totalPresentRecords = allRecords.where((r) => r.isPresent).length;
          final totalRecords = allRecords.length;
          final avgAttendance = totalRecords > 0 ? (totalPresentRecords / totalRecords * 100).toStringAsFixed(1) : "0";
          final totalPendingFees = students.fold(0.0, (sum, s) => sum + s.remainingFees);

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('SETI EDUCATION', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
              pw.Text('BATCH EXECUTIVE SUMMARY', style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 2, color: PdfColors.indigo),
              pw.SizedBox(height: 20),

              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo50,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Column(
                  children: [
                    _buildSummaryRow('Course', courseName),
                    _buildSummaryRow('Batch', batchName),
                    _buildSummaryRow('Reporting Month', monthStr),
                    _buildSummaryRow('Total Enrolled Students', totalStudents.toString()),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),

              pw.Text('KPI SNAPSHOT', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
              pw.SizedBox(height: 10),
              pw.Row(
                children: [
                  _buildAestheticStatCard('OPERATIONS', [
                    _buildSubStat('Avg Attendance', '$avgAttendance%', PdfColors.indigo),
                    _buildSubStat('Total Sessions', (totalRecords / (totalStudents > 0 ? totalStudents : 1)).toStringAsFixed(0), PdfColors.grey700),
                  ]),
                  pw.SizedBox(width: 15),
                  _buildAestheticStatCard('COLLECTIONS', [
                    _buildSubStat('Total Outstanding', 'INR ${totalPendingFees.toStringAsFixed(0)}', PdfColors.red),
                    _buildSubStat('Students with Dues', students.where((s) => s.remainingFees > 0).length.toString(), PdfColors.orange),
                  ]),
                ],
              ),
              pw.SizedBox(height: 40),

              pw.Text('STUDENT QUICK-LIST', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headers: ['ROLL NO', 'STUDENT NAME', 'ATTENDANCE %', 'FEE BALANCE'],
                data: students.map((s) {
                  final sRecords = allRecords.where((r) => r.studentId == s.id).toList();
                  final sPresent = sRecords.where((r) => r.isPresent).length;
                  final sPerc = sRecords.isNotEmpty ? (sPresent / sRecords.length * 100).toStringAsFixed(0) : "0";
                  return [
                    s.rollNumber,
                    s.name.toUpperCase(),
                    "$sPerc%",
                    "INR ${s.remainingFees.toStringAsFixed(0)}",
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellHeight: 20,
              ),

              pw.Spacer(),
              pw.Divider(color: PdfColors.grey300),
              pw.Text('This report contains detailed individual performance dossiers on the following pages.', 
                  style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic, color: PdfColors.grey)),
            ],
          );
        },
      ),
    );
    
    // --- Detailed Pages ---
    for (var student in students) {
      final studentRecords = allRecords.where((r) => r.studentId == student.id).toList();
      final studentLeaves = allLeaves.where((l) => l.studentId == student.id).toList();
      final payments = studentPayments[student.id] ?? [];
      
      _addDetailedStudentPage(
        pdf: pdf,
        student: student,
        records: studentRecords,
        leaves: studentLeaves,
        payments: payments,
        month: month,
        batchStartTime: batchStartTime,
      );
    }

    final dateStr = DateFormat('MMM_yyyy').format(month);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Batch_Monthly_Report_${batchName}_$dateStr.pdf',
    );
  }

  static pw.Widget _buildSummaryRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
        ],
      ),
    );
  }

  static Future<void> exportDetailedStudentMonthlyReport({
    required Student student,
    required String batchStartTime,
    required DateTime month,
    required List<AttendanceRecord> records,
    required List<LeaveRequest> leaves,
    required List<PaymentRecord> payments,
  }) async {
    final pdf = pw.Document();
    
    _addDetailedStudentPage(
      pdf: pdf,
      student: student,
      records: records,
      leaves: leaves,
      payments: payments,
      month: month,
      batchStartTime: batchStartTime,
    );

    final dateStr = DateFormat('MMM_yyyy').format(month);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Monthly_Report_${student.name}_$dateStr.pdf',
    );
  }

  static void _addDetailedStudentPage({
    required pw.Document pdf,
    required Student student,
    required List<AttendanceRecord> records,
    required List<LeaveRequest> leaves,
    required List<PaymentRecord> payments,
    required DateTime month,
    required String batchStartTime,
  }) {
    final monthStr = DateFormat('MMMM yyyy').format(month);
    
    // Calculations
    final presentDays = records.where((r) => r.isPresent).length;
    
    // Parse Batch Start Time
    TimeOfDay? startTime;
    try {
      final parts = batchStartTime.split(' ');
      final hm = parts[0].split(':');
      int h = int.parse(hm[0]);
      int m = int.parse(hm[1]);
      if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
      if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
      startTime = TimeOfDay(hour: h, minute: m);
    } catch (_) {}

    int lateDays = 0;
    if (startTime != null) {
      for (var r in records) {
        if (r.inTime != null) {
          final inTime = r.inTime!;
          if (inTime.hour > startTime.hour || 
             (inTime.hour == startTime.hour && inTime.minute > startTime.minute + 5)) {
            lateDays++;
          }
        }
      }
    }

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final sundayCount = _countSundays(month);
    final workingDays = daysInMonth - sundayCount;
    
    final leavesWithApp = leaves.length; 
    final absentDays = workingDays - presentDays - leavesWithApp;
    final totalUnexcused = absentDays > 0 ? absentDays : 0;

    final paidLast10Days = payments
        .where((p) => p.date.isAfter(DateTime.now().subtract(const Duration(days: 10))))
        .fold(0.0, (sum, p) => sum + p.amount);

    final nextPaymentDate = student.lastFeeUpdate?.add(const Duration(days: 30)) ?? DateTime.now().add(const Duration(days: 30));

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // --- Header Branding ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('SETI EDUCATION', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
                      pw.Text('Transforming Skills into Excellence', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('MONTHLY PERFORMANCE DOSSIER', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                      pw.Text(monthStr.toUpperCase(), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 2, color: PdfColors.indigo),
              pw.SizedBox(height: 15),

              // --- Student Identity Card ---
              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFE8EAF6), // indigo50
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Row(
                  children: [
                    pw.Container(
                      width: 50,
                      height: 50,
                      decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFC5CAE9), shape: pw.BoxShape.circle), // indigo100
                      child: pw.Center(child: pw.Text(student.rollNumber, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.indigo))),
                    ),
                    pw.SizedBox(width: 15),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(student.name.toUpperCase(), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF1A237E))), // indigo900
                        pw.Text('Course: ${student.courseName}', style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('Batch: ${student.batchName} | Start Time: ${batchStartTime}', style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // --- Statistics Grid ---
              pw.Row(
                children: [
                  _buildAestheticStatCard('ATTENDANCE', [
                    _buildSubStat('Present', presentDays.toString(), PdfColors.green),
                    _buildSubStat('Lates', lateDays.toString(), PdfColors.orange),
                    _buildSubStat('Leaves', leavesWithApp.toString(), PdfColors.teal),
                    _buildSubStat('Unexcused', totalUnexcused.toString(), PdfColors.red),
                  ]),
                  pw.SizedBox(width: 15),
                  _buildAestheticStatCard('FINANCIALS', [
                    _buildSubStat('Course Fee', 'INR ${student.totalFees.toStringAsFixed(0)}', PdfColor.fromInt(0xFF616161)), // grey700
                    _buildSubStat('Paid', 'INR ${(student.totalFees - student.remainingFees).toStringAsFixed(0)}', PdfColors.green),
                    _buildSubStat('Balance', 'INR ${student.remainingFees.toStringAsFixed(0)}', PdfColors.red),
                    _buildSubStat('Last 10 Days', 'INR ${paidLast10Days.toStringAsFixed(0)}', PdfColors.teal),
                  ]),
                ],
              ),
              pw.SizedBox(height: 25),

              // --- Recent Activity Tables ---
              pw.Text('REPORTS & TRANSACTIONS', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
              pw.SizedBox(height: 8),
              
              // Attendance Log (Short version)
              pw.TableHelper.fromTextArray(
                headers: ['DATE', 'IN TIME', 'OUT TIME', 'STATUS / TOPIC'],
                data: records.take(5).map((r) => [
                  r.date,
                  r.inTime != null ? DateFormat('hh:mm a').format(r.inTime!) : '-',
                  r.outTime != null ? DateFormat('hh:mm a').format(r.outTime!) : '-',
                  r.sessionTopic ?? 'Present',
                ]).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
                cellStyle: const pw.TextStyle(fontSize: 8),
                cellHeight: 18,
                rowDecoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFEEEEEE), width: 0.5))), // grey200
              ),
              
              pw.SizedBox(height: 15),

              // Payment History (Short version)
              if (payments.isNotEmpty)
                pw.TableHelper.fromTextArray(
                  headers: ['PAYMENT DATE', 'AMOUNT', 'METHOD', 'REMARKS'],
                  data: payments.take(3).map((p) => [
                    DateFormat('dd-MM-yyyy').format(p.date),
                    'INR ${p.amount.toStringAsFixed(0)}',
                    p.paymentMethod,
                    p.remarks.isNotEmpty ? p.remarks : 'Verified Installment',
                  ]).toList(),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  cellHeight: 18,
                  rowDecoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFEEEEEE), width: 0.5))), // grey200
                ),

              pw.Spacer(),
              
              // --- Footer ---
              pw.Divider(color: PdfColor.fromInt(0xFFE0E0E0)), // grey300
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('CONFIDENTIAL DOCUMENT - FOR INTERNAL USE ONLY', style: const pw.TextStyle(fontSize: 6, color: PdfColors.grey)),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Next Due: ${DateFormat('dd MMM yyyy').format(nextPaymentDate)}', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.red)),
                      pw.Text('Generated on: ${DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 6, color: PdfColors.grey)),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  static pw.Widget _buildAestheticStatCard(String title, List<pw.Widget> items) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColor.fromInt(0xFFEEEEEE)), // grey200
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF757575))), // grey600
            pw.SizedBox(height: 8),
            ...items,
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildSubStat(String label, String value, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
          pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  static int _countSundays(DateTime month) {
    int count = 0;
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    for (int i = 1; i <= lastDay; i++) {
      if (DateTime(month.year, month.month, i).weekday == DateTime.sunday) {
        count++;
      }
    }
    return count;
  }

  static pw.Widget _buildHeaderStat(String label, String value, {PdfColor? color}) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
        pw.SizedBox(height: 2),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }
}
