import 'package:flutter/material.dart';
import 'mark_attendance_page.dart';
import 'teacher_attendance_page.dart';
import 'teacher_leaves_page.dart';
import 'services/batch_service.dart';
import 'models/batch_model.dart';

class BatchesPage extends StatelessWidget {
  final String courseName;
  final bool isTeacher;
  final String? studentId;
  final String? studentName;
  final String? studentRollNumber;
  final String? studentBatch;

  BatchesPage({
    super.key,
    required this.courseName,
    this.isTeacher = false,
    this.studentId,
    this.studentName,
    this.studentRollNumber,
    this.studentBatch,
  });

  final BatchService _batchService = BatchService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(courseName),
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: StreamBuilder<List<Batch>>(
        stream: _batchService.getBatches(courseName),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allBatchesFromDb = snapshot.data ?? [];
          
          // Filter batches if student logs in
          final batches = isTeacher || studentBatch == null
              ? allBatchesFromDb
              : allBatchesFromDb.where((b) => b.name == studentBatch).toList();

          if (batches.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.layers_clear_rounded, size: 64, color: Colors.grey.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  Text(
                    "No batches available yet",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  if (isTeacher) ...[
                    const SizedBox(height: 8),
                    const Text("Click the + button to add the first batch.", style: TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: batches.length,
            itemBuilder: (context, index) {
              final batch = batches[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.groups_rounded, color: Theme.of(context).primaryColor),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            batch.name,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A237E)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildBatchStatus(batch.time),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              batch.time,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: isTeacher
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.note_alt_outlined, color: Colors.orange),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TeacherLeavesPage(batchName: batch.name),
                                  ),
                                ),
                              ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent),
                                  onPressed: () => _showEditBatchDialog(context, batch),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                                  onPressed: () => _confirmDeleteBatch(context, batch),
                                ),
                              const Icon(Icons.chevron_right, color: Colors.grey),
                            ],
                          )
                        : const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () {
                      if (isTeacher) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TeacherAttendancePage(
                              courseName: courseName,
                              batchName: batch.name,
                            ),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MarkAttendancePage(
                              courseName: courseName,
                              batchName: batch.name,
                              batchTime: batch.time,
                              studentId: studentId,
                              studentName: studentName,
                              studentRollNumber: studentRollNumber,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: isTeacher
          ? FloatingActionButton.extended(
              onPressed: () => _showAddBatchDialog(context),
              backgroundColor: Theme.of(context).primaryColor,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text("Add Batch", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }

  void _showAddBatchDialog(BuildContext context) {
    final nameController = TextEditingController();
    final timeController = TextEditingController();
    final latController = TextEditingController();
    final lonController = TextEditingController();
    final radiusController = TextEditingController(text: "500");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Setup New Batch", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Batch Name",
                hintText: "e.g. Morning Batch A",
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: timeController,
              decoration: InputDecoration(
                labelText: "Time Range",
                hintText: "e.g. 9:00 AM - 11:00 AM",
                prefixIcon: const Icon(Icons.access_time_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            const Text("Geofencing (Optional)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: latController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Latitude",
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: lonController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Longitude",
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: radiusController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Radius (Meters)",
                prefixIcon: const Icon(Icons.radar_rounded),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty && timeController.text.isNotEmpty) {
                final newBatch = Batch(
                  id: '',
                  name: nameController.text.trim(),
                  time: timeController.text.trim(),
                  courseName: courseName,
                  latitude: double.tryParse(latController.text),
                  longitude: double.tryParse(lonController.text),
                  radius: double.tryParse(radiusController.text),
                );
                await _batchService.addBatch(newBatch);
                Navigator.pop(context);
              }
            },
            child: const Text("Create Batch"),
          ),
        ],
      ),
    );
  }

  void _showEditBatchDialog(BuildContext context, Batch batch) {
    final nameController = TextEditingController(text: batch.name);
    final timeController = TextEditingController(text: batch.time);
    final latController = TextEditingController(text: batch.latitude?.toString() ?? "");
    final lonController = TextEditingController(text: batch.longitude?.toString() ?? "");
    final radiusController = TextEditingController(text: batch.radius?.toString() ?? "500");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Edit Batch Details", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "Batch Name",
                  prefixIcon: const Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText: "Time Range",
                  prefixIcon: const Icon(Icons.access_time_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              const Text("Geofencing Configuration", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: latController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Latitude",
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: lonController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Longitude",
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: radiusController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Radius (Meters)",
                  prefixIcon: const Icon(Icons.radar_rounded),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty && timeController.text.isNotEmpty) {
                final updatedBatch = Batch(
                  id: batch.id,
                  name: nameController.text.trim(),
                  time: timeController.text.trim(),
                  courseName: courseName,
                  latitude: double.tryParse(latController.text),
                  longitude: double.tryParse(lonController.text),
                  radius: double.tryParse(radiusController.text),
                );
                await _batchService.updateBatch(updatedBatch);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Batch updated successfully!")),
                );
              }
            },
            child: const Text("Update Changes"),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteBatch(BuildContext context, Batch batch) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Batch?", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
        content: Text("Are you sure you want to delete '${batch.name}'? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await _batchService.deleteBatch(batch.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Batch '${batch.name}' deleted successfully")),
              );
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchStatus(String timeStr) {
    try {
      final now = DateTime.now();
      final timeParts = timeStr.split('-').map((t) => t.trim()).toList();
      final startTimeStr = timeParts[0];
      final endTimeStr = timeParts[1];

      DateTime parseTime(String s) {
        // Normalize time string: replace Narrow Non-Breaking Space (U+202F) 
        // with a standard space (U+0020).
        final normalized = s.replaceAll('\u202F', ' ').replaceAll('\u00A0', ' ').trim();
        final comp = normalized.split(' ');
        final hm = comp[0].split(':');
        int h = int.parse(hm[0]);
        int m = int.parse(hm[1]);
        if (comp[1].toUpperCase().contains('PM') && h != 12) h += 12;
        if (comp[1].toUpperCase().contains('AM') && h == 12) h = 0;
        return DateTime(now.year, now.month, now.day, h, m);
      }

      final start = parseTime(startTimeStr);
      final end = parseTime(endTimeStr);

      if (now.isAfter(start) && now.isBefore(end)) {
        return _buildStatusBadge("LIVE", Colors.green);
      } else if (now.isBefore(start) && start.difference(now).inHours < 2) {
        return _buildStatusBadge("UPCOMING", Colors.blue);
      }
    } catch (e) {
      debugPrint("Error parsing batch time: $e");
    }
    return const SizedBox.shrink();
  }

  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.bold),
      ),
    );
  }
}
