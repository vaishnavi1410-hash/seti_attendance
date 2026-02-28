import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/holiday_model.dart';
import 'services/holiday_service.dart';

class AcademicCalendarPage extends StatelessWidget {
  const AcademicCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text("Academic Calendar"),
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: StreamBuilder<List<Holiday>>(
        stream: HolidayService().getHolidays(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final holidays = snapshot.data ?? [];

          if (holidays.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_available, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text("No holidays listed yet.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            itemCount: holidays.length,
            itemBuilder: (context, index) {
              final holiday = holidays[index];
              final isToday = DateFormat('yyyy-MM-dd').format(holiday.date) == 
                              DateFormat('yyyy-MM-dd').format(DateTime.now());

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: isToday ? Theme.of(context).primaryColor.withOpacity(0.1) : Colors.black.withOpacity(0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                  border: isToday ? Border.all(color: Theme.of(context).primaryColor.withOpacity(0.3), width: 1.5) : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isToday ? Colors.blue.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isToday ? Icons.stars_rounded : Icons.celebration_rounded,
                                color: isToday ? Colors.blue : Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    holiday.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1A237E)),
                                  ),
                                  Text(
                                    DateFormat('EEEE, MMM d').format(holiday.date),
                                    style: TextStyle(color: isToday ? Colors.blue : Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                            if (isToday)
                              _buildTodayBadge(),
                          ],
                        ),
                        if (holiday.description.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Divider(height: 1, color: Color(0xFFF1F4FF)),
                          const SizedBox(height: 12),
                          Text(
                            holiday.description,
                            style: TextStyle(color: Colors.grey.shade700, fontSize: 14, height: 1.4),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTodayBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.blue, Color(0xFF0D47A1)]),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Text(
        "TODAY",
        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
