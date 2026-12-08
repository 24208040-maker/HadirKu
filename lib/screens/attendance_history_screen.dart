import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/attendance_service.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final AppUser user;

  const AttendanceHistoryScreen({
    super.key,
    required this.user,
  });

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final AttendanceService attendanceService = AttendanceService();

  int selectedMeetingNumber = 0; // 0 artinya Semua Pertemuan
  bool isLoading = true;

  // Data untuk Dosen
  List<Map<String, dynamic>> lecturerSessions = [];
  Map<String, List<Map<String, dynamic>>> sessionAttendeesMap = {};

  // Data untuk Mahasiswa
  List<Map<String, dynamic>> studentAttendances = [];

  bool get isLecturer =>
      widget.user.role.toLowerCase().contains('dosen') ||
      widget.user.role.toLowerCase() == 'lecturer';

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);

    try {
      if (isLecturer) {
        final sessions = await attendanceService.fetchLecturerSessions(widget.user.uid);
        lecturerSessions = sessions;

        // Fetch attendees untuk setiap sesi
        for (var session in sessions) {
          final sessionId = session['id']?.toString() ?? '';
          if (sessionId.isNotEmpty) {
            final attendees = await attendanceService.fetchSessionAttendees(sessionId);
            sessionAttendeesMap[sessionId] = attendees;
          }
        }
      } else {
        final attendances = await attendanceService.fetchStudentAttendances(widget.user.uid);
        studentAttendances = attendances;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data riwayat: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  String formatDateTime(dynamic dateStr) {
    if (dateStr == null) return '-';
    final dt = DateTime.tryParse(dateStr.toString())?.toLocal();
    if (dt == null) return dateStr.toString();
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  List<Map<String, dynamic>> getFilteredLecturerSessions() {
    if (selectedMeetingNumber == 0) {
      return lecturerSessions;
    }
    final List<Map<String, dynamic>> filtered = [];
    for (int i = 0; i < lecturerSessions.length; i++) {
      final s = lecturerSessions[i];
      final meetingNum = s['meeting_number'] ?? (i + 1);
      if (meetingNum == selectedMeetingNumber) {
        filtered.add(s);
      }
    }
    return filtered;
  }

  List<Map<String, dynamic>> getFilteredStudentAttendances() {
    if (selectedMeetingNumber == 0) {
      return studentAttendances;
    }
    return studentAttendances.where((a) {
      final session = a['class_sessions'];
      if (session != null && session['meeting_number'] != null) {
        return session['meeting_number'] == selectedMeetingNumber;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final title = isLecturer ? 'Rekap Kehadiran Per Pertemuan' : 'Riwayat Kehadiran Mahasiswa';
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Column(
        children: [
          // Filter Pilih Pertemuan Ke-
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.filter_list, color: primaryColor),
                const SizedBox(width: 10),
                const Text(
                  'Filter Pertemuan:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: selectedMeetingNumber,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem<int>(
                            value: 0,
                            child: Text('Semua Pertemuan'),
                          ),
                          ...List.generate(16, (i) => i + 1).map((n) {
                            return DropdownMenuItem<int>(
                              value: n,
                              child: Text('Pertemuan Ke-$n'),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => selectedMeetingNumber = val);
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Body Content
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: loadData,
                    child: isLecturer ? buildLecturerView() : buildStudentView(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget buildLecturerView() {
    final filteredSessions = getFilteredLecturerSessions();
    final primaryColor = Theme.of(context).primaryColor;

    if (filteredSessions.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 60),
          Icon(Icons.assignment_late_outlined, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Belum ada data perkuliahan untuk filter ini',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredSessions.length,
      itemBuilder: (context, index) {
        final session = filteredSessions[index];
        final sessionId = session['id']?.toString() ?? '';
        final course = session['courses'];
        final courseName = course?['course_name'] ?? 'Mata Kuliah';
        final courseCode = course?['course_code'] ?? '-';
        final meetingNum = session['meeting_number'] ?? (index + 1);
        final startsAtStr = session['starts_at'];
        final attendees = sessionAttendeesMap[sessionId] ?? [];

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: primaryColor,
              child: Text(
                'P$meetingNum',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            title: Text(
              '$courseName (Pertemuan $meetingNum)',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Kode: $courseCode | Waktu: ${formatDateTime(startsAtStr)}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${attendees.length} Hadir',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Daftar Mahasiswa Hadir:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
              if (attendees.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Belum ada mahasiswa yang absen pada sesi ini',
                    style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: attendees.length,
                  itemBuilder: (ctx, idx) {
                    final att = attendees[idx];
                    final userMap = att['users'] is Map ? att['users'] as Map : null;
                    final studentName = userMap?['name'] ?? userMap?['nama'] ?? 'Mahasiswa #${idx + 1}';
                    final studentEmail = userMap?['email'] ?? '';
                    final time = formatDateTime(att['created_at'] ?? att['attended_at']);

                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.check_circle, color: Colors.green, size: 20),
                      title: Text(studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: studentEmail.isNotEmpty ? Text(studentEmail) : null,
                      trailing: Text(time, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget buildStudentView() {
    final filtered = getFilteredStudentAttendances();

    if (filtered.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 60),
          Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Belum ada riwayat absensi untuk filter ini',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final item = filtered[index];
        final session = item['class_sessions'];
        final course = session?['courses'];
        final courseName = course?['course_name'] ?? 'Mata Kuliah';
        final meetingNum = session?['meeting_number'] ?? '-';
        final timeStr = formatDateTime(item['created_at'] ?? item['attended_at']);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(Icons.check, color: Colors.white),
            ),
            title: Text(
              courseName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Pertemuan Ke-$meetingNum\nWaktu Absen: $timeStr'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'HADIR',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
