import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'models/attendance_record.dart';
import 'services/attendance_service.dart';
import 'services/batch_service.dart';
import 'models/batch_session.dart';
import 'models/batch_model.dart';

class MarkAttendancePage extends StatefulWidget {
  final String courseName;
  final String batchName;
  final String batchTime;
  final String? studentId;
  final String? studentName;
  final String? studentRollNumber; // Added this

  const MarkAttendancePage({
    super.key,
    required this.courseName,
    required this.batchName,
    required this.batchTime,
    this.studentId,
    this.studentName,
    this.studentRollNumber,
  });

  @override
  State<MarkAttendancePage> createState() => _MarkAttendancePageState();
}

class _MarkAttendancePageState extends State<MarkAttendancePage> {
  final AttendanceService _attendanceService = AttendanceService();
  final BatchService _batchService = BatchService();
  
  Batch? _batchInfo;
  late final String studentId;
  late final String studentName;
  late final String? studentRollNumber; // Added this

  // Geofencing Constants (SHRIYASH EDUCATION AND TRAINING INSTITUTE, Miraj)
  static const double campusLatitude = 16.8295385;
  static const double campusLongitude = 74.6391513;
  static const double allowedRadiusInMeters = 500.0;

  bool _isCheckingLocation = false;

  @override
  void initState() {
    super.initState();
    studentId = widget.studentId ?? "test_student_1";
    studentName = widget.studentName ?? "Test Student";
    studentRollNumber = widget.studentRollNumber;
    _fetchBatchInfo();
  }

  Future<void> _fetchBatchInfo() async {
    final batch = await _batchService.getBatchByName(widget.courseName, widget.batchName);
    if (mounted) {
      setState(() => _batchInfo = batch);
    }
  }

  Future<double> _getDistanceToCampus() async {
    setState(() => _isCheckingLocation = true);
    
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Location services are disabled. Please enable GPS.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Location permissions are denied.';
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied. Please enable them in settings.';
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      // Use batch-specific location if set, otherwise fallback to institute campus
      final targetLat = _batchInfo?.latitude ?? campusLatitude;
      final targetLon = _batchInfo?.longitude ?? campusLongitude;
      final targetRadius = _batchInfo?.radius ?? allowedRadiusInMeters;

      double distanceInMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        targetLat,
        targetLon,
      );

      if (kDebugMode) {
        print("Distance from target: ${distanceInMeters.toStringAsFixed(2)}m (Max: ${targetRadius.toInt()}m)");
      }

      return distanceInMeters;
    } catch (e) {
      if (kDebugMode) print("Geofencing Error: $e");
      rethrow;
    } finally {
      setState(() => _isCheckingLocation = false);
    }
  }

  bool _isWithinBatchTime(String timeRange) {
    try {
      // Format: "8:00 AM - 10:00 AM"
      final parts = timeRange.split(" - ");
      if (parts.length != 2) return false;

      final now = TimeOfDay.now();
      final start = _parseTime(parts[0]);
      final end = _parseTime(parts[1]);

      final nowMinutes = now.hour * 60 + now.minute;
      final startMinutes = start.hour * 60 + start.minute;
      final endMinutes = end.hour * 60 + end.minute;

      return nowMinutes >= startMinutes && nowMinutes <= endMinutes;
    } catch (e) {
      if (kDebugMode) print("Error parsing time: $e");
      return false; // Fail safe
    }
  }

  TimeOfDay _parseTime(String timeStr) {
    try {
      // Normalize time string: replace Narrow Non-Breaking Space (U+202F) 
      // with a standard space (U+0020) which DateFormat.jm expects.
      final normalizedTime = timeStr.replaceAll('\u202F', ' ').replaceAll('\u00A0', ' ').trim();
      
      // Expected format "1:30 PM"
      final format = DateFormat.jm(); 
      final dt = format.parse(normalizedTime);
      return TimeOfDay.fromDateTime(dt);
    } catch (e) {
      if (kDebugMode) print("Initial parse failed for '$timeStr', trying fallback: $e");
      
      // Fallback: Manually parse "H:mm AM/PM" if DateFormat fails
      try {
        final components = timeStr.split(' ');
        final hm = components[0].split(':');
        int hour = int.parse(hm[0]);
        int minute = int.parse(hm[1]);
        final amPm = components[1].toUpperCase();
        
        if (amPm.contains('PM') && hour != 12) hour += 12;
        if (amPm.contains('AM') && hour == 12) hour = 0;
        
        return TimeOfDay(hour: hour, minute: minute);
      } catch (fallbackError) {
        if (kDebugMode) print("Fallback parse failed: $fallbackError");
        rethrow;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text("Daily Attendance"),
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: _isCheckingLocation 
          ? _buildLocationCheckingState()
          : StreamBuilder<AttendanceRecord?>(
              stream: _attendanceService.getTodayRecordStream(studentId, widget.batchName),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final record = snapshot.data;
                final isMarkedIn = record != null && record.inTime != null;
                final isMarkedOut = record != null && record.outTime != null;

                return Column(
                  children: [
                    const SizedBox(height: 20),
                    _buildHeaderCard(),
                    const SizedBox(height: 20),
                    _buildTopicDisplay(),
                    const SizedBox(height: 32),
                    
                    if (!isMarkedIn)
                      _buildPremiumStatusCard(
                        "Not Started",
                        Icons.timer_outlined,
                        Colors.grey.shade600,
                        "Your attendance for today is pending.",
                      ),
                    if (isMarkedIn && !isMarkedOut)
                      _buildPremiumStatusCard(
                        "Clocked In",
                        Icons.login_rounded,
                        Colors.green.shade600,
                        "Record started at ${DateFormat('hh:mm a').format(record.inTime!)}",
                      ),
                    if (isMarkedOut)
                      _buildPremiumStatusCard(
                        "Attendance Complete",
                        Icons.verified_rounded,
                        Theme.of(context).primaryColor,
                        "Successfully recorded for both sessions today.",
                      ),

                    if (isMarkedOut) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.1)),
                        ),
                        child: Column(
                          children: [
                            _buildTimeRow("Login Time", DateFormat('hh:mm a').format(record.inTime!)),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(height: 1),
                            ),
                            _buildTimeRow("Logout Time", DateFormat('hh:mm a').format(record.outTime!)),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),

                    if (!isMarkedIn)
                      _buildActionButton(
                        "MARK IN-TIME",
                        Icons.fingerprint_rounded,
                        Colors.green.shade700,
                        () {
                          if (_isWithinBatchTime(widget.batchTime)) {
                            _markIn();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Cannot mark In-Time outside batch hours."),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      ),

                    if (isMarkedIn && !isMarkedOut)
                      _buildActionButton(
                        "MARK OUT-TIME",
                        Icons.logout_rounded,
                        Colors.red.shade700,
                        () => _markOut(),
                      ),
                      
                    const SizedBox(height: 40),
                  ],
                );
              },
            ),
      ),
    );
  }

  Widget _buildLocationCheckingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildRadarAnimation(),
          const SizedBox(height: 40),
          Text(
            "Verifying Location...",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor, letterSpacing: -0.5),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
               _batchInfo?.latitude != null 
                  ? "Please stay within the assigned location area"
                  : "Please stay within the campus area",
              style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        for (double i = 1; i <= 3; i++)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(seconds: (i * 1.5).toInt()),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Container(
                width: 100 * value * i,
                height: 100 * value * i,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).primaryColor.withOpacity(1.0 - value),
                    width: 2,
                  ),
                ),
              );
            },
            onEnd: () {}, // Handled by repetitive builder if needed, but for simple effect this is okay
          ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 40),
        ),
      ],
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            widget.courseName,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            widget.batchName,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.access_time_filled, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(
                  widget.batchTime,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumStatusCard(String status, IconData icon, Color color, String details) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 16),
          Text(
            status,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            details,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 1.05),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeInOutSine,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopicDisplay() {
    return StreamBuilder<BatchSession?>(
      stream: _attendanceService.getBatchSessionStream(widget.courseName, widget.batchName),
      builder: (context, snapshot) {
        final topic = snapshot.data?.topicName ?? "Finalizing topic...";
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.class_rounded, color: Colors.orange, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Today's Topic", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(
                      topic,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _markIn() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      double distance = await _getDistanceToCampus();
      final targetRadius = _batchInfo?.radius ?? allowedRadiusInMeters;
      
      if (distance > targetRadius) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text("Cannot mark In-Time. You are ${distance.toStringAsFixed(0)}m away (Allowed radius: ${targetRadius.toInt()}m)."),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      await _attendanceService.markIn(
        studentId: studentId,
        studentName: studentName,
        studentRollNumber: studentRollNumber, // Pass it here
        courseName: widget.courseName,
        batchName: widget.batchName,
      );
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text("Marked In-Time successfully!")),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
         SnackBar(
           content: Text("Error: $e"),
           backgroundColor: Colors.red,
         ),
      );
    }
  }

  Future<void> _markOut() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      double distance = await _getDistanceToCampus();
      final targetRadius = _batchInfo?.radius ?? allowedRadiusInMeters;

      if (distance > targetRadius) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text("Cannot mark Out-Time. You are ${distance.toStringAsFixed(0)}m away (Allowed radius: ${targetRadius.toInt()}m)."),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      _showFeedbackDialog();
    } catch (e) {
      scaffoldMessenger.showSnackBar(
         SnackBar(
           content: Text("Error: $e"),
           backgroundColor: Colors.red,
         ),
      );
    }
  }

  void _showFeedbackDialog() {
    final facultyInController = TextEditingController();
    final facultyOutController = TextEditingController();
    final topicController = TextEditingController();
    String facultyCooperation = 'Excellent';
    String topicExplanation = 'Excellent';
    String topicNotes = 'Received';
    bool dressCode = true;
    bool idCard = true;
    bool mobileUsed = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Session Feedback", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Please provide session details to complete your attendance.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 20),
                    _buildDialogTextField(facultyInController, "Faculty In-Time", Icons.login_rounded),
                    const SizedBox(height: 12),
                    _buildDialogTextField(facultyOutController, "Faculty Out-Time", Icons.logout_rounded),
                    const SizedBox(height: 12),
                    _buildDialogTextField(topicController, "Topic Covered", Icons.topic_outlined),
                    const SizedBox(height: 16),
                    _buildDropdown("Faculty Co-operation", facultyCooperation, ['Excellent', 'Good', 'Average', 'Poor'], (val) {
                      setDialogState(() => facultyCooperation = val!);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdown("Topic Explanation", topicExplanation, ['Excellent', 'Good', 'Average', 'Poor'], (val) {
                      setDialogState(() => topicExplanation = val!);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdown("Topic Notes", topicNotes, ['Received', 'Not Received'], (val) {
                      setDialogState(() => topicNotes = val!);
                    }),
                    const SizedBox(height: 16),
                    _buildSwitch("Following Dress Code?", dressCode, (val) {
                      setDialogState(() => dressCode = val);
                    }),
                    _buildSwitch("Wearing ID Card?", idCard, (val) {
                      setDialogState(() => idCard = val);
                    }),
                    _buildSwitch("Mobile Used in Class?", mobileUsed, (val) {
                      setDialogState(() => mobileUsed = val);
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: () async {
                    if (facultyInController.text.trim().isEmpty || 
                        facultyOutController.text.trim().isEmpty || 
                        topicController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("All fields (Faculty times and Topic) are compulsory!"),
                          backgroundColor: Colors.orange,
                        )
                      );
                      return;
                    }
                    
                    final navigator = Navigator.of(context);
                    final sm = ScaffoldMessenger.of(context);
                    
                    try {
                      await _attendanceService.markOut(
                        studentId: studentId,
                        batchName: widget.batchName,
                        facultyInTime: facultyInController.text,
                        facultyOutTime: facultyOutController.text,
                        sessionTopic: topicController.text,
                        facultyCooperation: facultyCooperation,
                        topicExplanation: topicExplanation,
                        topicNotes: topicNotes,
                        dressCodeCompliance: dressCode,
                        idCardCompliance: idCard,
                        mobileUsageCompliance: mobileUsed,
                      );
                      navigator.pop();
                      sm.showSnackBar(const SnackBar(content: Text("Attendance completed with feedback!")));
                    } catch (e) {
                      sm.showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text("Submit & Mark Out"),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Widget _buildDialogTextField(TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildSwitch(String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}
