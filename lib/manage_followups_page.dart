import 'package:flutter/material.dart';
import 'services/followup_service.dart';
import 'models/followup_model.dart';

class ManageFollowupsPage extends StatefulWidget {
  const ManageFollowupsPage({super.key});

  @override
  State<ManageFollowupsPage> createState() => _ManageFollowupsPageState();
}

class _ManageFollowupsPageState extends State<ManageFollowupsPage> {
  final FollowupService _followupService = FollowupService();
  final TextEditingController _remarksFilterController = TextEditingController();
  String? _filterStatus;
  String? _filterCourse;
  String? _filterNameOrPhone;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Call Follow-ups"),
        backgroundColor: Colors.indigo.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            tooltip: "Filter By",
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildActiveFiltersInfo(),
          Expanded(
            child: StreamBuilder<List<FollowupContact>>(
              stream: _followupService.getFollowups(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var contacts = snapshot.data ?? [];
                
                // Apply Filters
                if (_filterNameOrPhone != null && _filterNameOrPhone!.isNotEmpty) {
                  contacts = contacts.where((c) => 
                    c.name.toLowerCase().contains(_filterNameOrPhone!.toLowerCase()) || 
                    c.phoneNumber.contains(_filterNameOrPhone!)
                  ).toList();
                }
                if (_filterStatus != null) {
                  contacts = contacts.where((c) => c.status == _filterStatus).toList();
                }
                if (_filterCourse != null) {
                  contacts = contacts.where((c) => c.courseOfInterest == _filterCourse).toList();
                }
                if (_remarksFilterController.text.isNotEmpty) {
                  contacts = contacts.where((c) => 
                    c.remarks.toLowerCase().contains(_remarksFilterController.text.toLowerCase())
                  ).toList();
                }

                if (contacts.isEmpty) {
                  return _buildEmptyState();
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
                        columnSpacing: 24,
                        columns: const [
                          DataColumn(label: Text("Name", style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text("Phone", style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text("Course", style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text("Status", style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text("Remarks", style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text("Actions", style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: contacts.map((contact) => _buildDataRow(contact)).toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddContactDialog,
        backgroundColor: Colors.indigo.shade800,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text("New Contact", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildActiveFiltersInfo() {
    bool hasFilters = _filterStatus != null || _filterCourse != null || _remarksFilterController.text.isNotEmpty || _filterNameOrPhone != null;
    if (!hasFilters) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.amber.shade50,
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.amber),
          const SizedBox(width: 8),
          const Text("Active Filters Applied", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() {
                _filterStatus = null;
                _filterCourse = null;
                _filterNameOrPhone = null;
                _remarksFilterController.clear();
              });
            },
            child: const Text("Clear All", style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  DataRow _buildDataRow(FollowupContact contact) {
    Color statusColor;
    switch (contact.status) {
      case 'Interested': statusColor = Colors.green; break;
      case 'Not Interested': statusColor = Colors.red; break;
      case 'Call Again': statusColor = Colors.orange; break;
      case 'Converted': statusColor = Colors.teal; break;
      default: statusColor = Colors.blue;
    }

    return DataRow(cells: [
      DataCell(Text(contact.name, style: const TextStyle(fontWeight: FontWeight.w500))),
      DataCell(Text(contact.phoneNumber)),
      DataCell(Text(contact.courseOfInterest ?? "-")),
      DataCell(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withAlpha(25),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(contact.status, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
      )),
      DataCell(SizedBox(width: 200, child: Text(contact.remarks, overflow: TextOverflow.ellipsis))),
      DataCell(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.call, color: Colors.indigo, size: 20),
            onPressed: () => _showLogCallSheet(contact),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            onPressed: () => _confirmDelete(contact),
          ),
        ],
      )),
    ]);
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.filter_list_rounded, color: Colors.indigo),
              const SizedBox(width: 10),
              const Text("Filter Contacts"),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("By Name or Phone", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                TextField(
                  onChanged: (val) => setDialogState(() => _filterNameOrPhone = val.isEmpty ? null : val),
                  decoration: InputDecoration(
                    hintText: "Enter name or phone...",
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _filterNameOrPhone != null ? IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () => setDialogState(() => _filterNameOrPhone = null),
                    ) : null,
                  ),
                ),
                const SizedBox(height: 16),
                const Text("By Status", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                DropdownButton<String>(
                  value: _filterStatus,
                  isExpanded: true,
                  hint: const Text("Select Status"),
                  items: [null, 'Pending', 'Interested', 'Not Interested', 'Call Again', 'Converted'].map((status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(status ?? "All Statuses"),
                    );
                  }).toList(),
                  onChanged: (val) => setDialogState(() => _filterStatus = val),
                ),
                const SizedBox(height: 16),
                const Text("By Remarks", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                TextField(
                  controller: _remarksFilterController,
                  decoration: const InputDecoration(
                    hintText: "Search in remarks...",
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                const Text("By Course", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                TextField(
                  onChanged: (val) => setDialogState(() => _filterCourse = val.isEmpty ? null : val),
                  decoration: const InputDecoration(
                    hintText: "Enter course name...",
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _filterStatus = null;
                  _filterCourse = null;
                  _filterNameOrPhone = null;
                  _remarksFilterController.clear();
                });
                Navigator.pop(context);
              },
              child: const Text("Reset"),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {});
                Navigator.pop(context);
              },
              child: const Text("Apply Filters"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.contact_phone_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("No contacts match your filters", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          TextButton(
            onPressed: () => setState(() {
              _filterStatus = null;
              _filterCourse = null;
              _filterNameOrPhone = null;
              _remarksFilterController.clear();
            }),
            child: const Text("Clear All Filters"),
          ),
        ],
      ),
    );
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final courseController = TextEditingController();
    final remarksController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Add Follow-up Contact"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "Candidate Name", prefixIcon: Icon(Icons.person))),
              TextField(controller: phoneController, decoration: const InputDecoration(labelText: "Phone Number", prefixIcon: Icon(Icons.phone)), keyboardType: TextInputType.phone),
              TextField(controller: courseController, decoration: const InputDecoration(labelText: "Course Interest (Optional)", prefixIcon: Icon(Icons.school))),
              TextField(controller: remarksController, decoration: const InputDecoration(labelText: "Initial Remarks", prefixIcon: Icon(Icons.note)), maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty && phoneController.text.isNotEmpty) {
                final nav = Navigator.of(context);
                final contact = FollowupContact(
                  id: '',
                  name: nameController.text.trim(),
                  phoneNumber: phoneController.text.trim(),
                  courseOfInterest: courseController.text.trim().isEmpty ? null : courseController.text.trim(),
                  remarks: remarksController.text.trim(),
                  createdAt: DateTime.now(),
                );
                await _followupService.addFollowup(contact);
                if (mounted) nav.pop();
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showLogCallSheet(FollowupContact contact) {
    final remarksController = TextEditingController(text: contact.remarks);
    String currentStatus = contact.status;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Log Call: ${contact.name}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: remarksController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Updated Remarks",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              const SizedBox(height: 20),
              const Text("Update Status:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ['Pending', 'Interested', 'Not Interested', 'Call Again', 'Converted'].map((status) {
                  final isSelected = currentStatus == status;
                  return ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    selectedColor: Colors.indigo,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                    onSelected: (selected) {
                      if (selected) setSheetState(() => currentStatus = status);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    await _followupService.logCall(
                      id: contact.id,
                      newRemarks: remarksController.text.trim(),
                      newStatus: currentStatus,
                    );
                    if (mounted) nav.pop();
                  },
                  child: const Text("UPDATE CONTACT"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(FollowupContact contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Contact?"),
        content: Text("Delete ${contact.name} from follow-ups?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final nav = Navigator.of(context);
              await _followupService.deleteFollowup(contact.id);
              if (mounted) nav.pop();
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
