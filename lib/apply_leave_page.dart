import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/leave_model.dart';
import 'services/leave_service.dart';

class ApplyLeavePage extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String courseName;
  final String batchName;

  const ApplyLeavePage({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.courseName,
    required this.batchName,
  });

  @override
  State<ApplyLeavePage> createState() => _ApplyLeavePageState();
}

class _ApplyLeavePageState extends State<ApplyLeavePage> {
  final LeaveService _leaveService = LeaveService();
  final TextEditingController _reasonController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _submitLeave() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    if (_startDate == null || _endDate == null || _reasonController.text.isEmpty) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text("End date cannot be before start date")),
      );
      return;
    }

    try {
      final request = LeaveRequest(
        studentId: widget.studentId,
        studentName: widget.studentName,
        courseName: widget.courseName,
        batchName: widget.batchName,
        startDate: _startDate!,
        endDate: _endDate!,
        reason: _reasonController.text.trim(),
        appliedAt: DateTime.now(),
      );

      await _leaveService.applyLeave(request);
      _reasonController.clear();
      setState(() {
        _startDate = null;
        _endDate = null;
      });
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text("Leave application submitted successfully!")),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text("Leave Management"),
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFormSection(),
              const SizedBox(height: 32),
              const Row(
                children: [
                  Icon(Icons.history_rounded, size: 20, color: Color(0xFF1A237E)),
                  SizedBox(width: 8),
                  Text(
                    "Leave History",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildHistorySection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "New Application",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildDateField("From", _startDate, () => _selectDate(context, true)),
              const SizedBox(width: 12),
              _buildDateField("To", _endDate, () => _selectDate(context, false)),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: "Reason for leave (e.g. Health issues, Family event)",
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitLeave,
              icon: const Icon(Icons.send_rounded),
              label: const Text("SUBMIT APPLICATION"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(String label, DateTime? date, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F4FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE0E5F2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF1A237E)),
                  const SizedBox(width: 8),
                  Text(
                    date == null ? "Select Date" : DateFormat('dd MMM').format(date),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistorySection() {
    return StreamBuilder<List<LeaveRequest>>(
      stream: _leaveService.getStudentLeaves(widget.studentId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final leaves = snapshot.data ?? [];
        if (leaves.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(Icons.description_outlined, size: 48, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                const Text("No leave history found", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leaves.length,
          itemBuilder: (context, index) {
            final leave = leaves[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.event_note_rounded, color: Colors.blue, size: 20),
                ),
                title: Text(
                  "${DateFormat('MMM dd').format(leave.startDate)} - ${DateFormat('MMM dd').format(leave.endDate)}",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(leave.reason, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: const Text(
                    "PENDING",
                    style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 10),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
