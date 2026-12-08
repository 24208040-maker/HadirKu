import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../services/attendance_service.dart';

class RiwayatMahasiswaScreen extends StatefulWidget {
  const RiwayatMahasiswaScreen({super.key});

  @override
  State<RiwayatMahasiswaScreen> createState() =>
      _RiwayatMahasiswaScreenState();
}

class _RiwayatMahasiswaScreenState
    extends State<RiwayatMahasiswaScreen> {
  final supabase = Supabase.instance.client;
  final attendanceService = AttendanceService();

  List<Map<String, dynamic>> riwayat = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    ambilRiwayat();
  }

  Future<void> ambilRiwayat() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Pengguna belum login.');
      }

      final list = await attendanceService.fetchStudentAttendances(user.id);

      if (!mounted) return;

      setState(() {
        riwayat = list;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FD),
      appBar: AppBar(
        title: const Text('Riwayat Kehadiran Mahasiswa'),
        backgroundColor: const Color(0xFF3155D9),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: ambilRiwayat,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? ListView(
          children: [
            const SizedBox(height: 100),
            Center(
              child: Text(
                'Gagal mengambil riwayat:\n$errorMessage',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        )
            : riwayat.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 150),
            Icon(Icons.history, size: 70, color: Colors.grey),
            SizedBox(height: 12),
            Center(
              child: Text(
                'Belum ada riwayat kehadiran',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          ],
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: riwayat.length,
          itemBuilder: (context, index) {
            final item = riwayat[index];

            final session = item['class_sessions'];
            final course = session is Map
                ? session['courses']
                : null;

            final namaMK = course is Map
                ? course['course_name'] ?? 'Mata Kuliah'
                : 'Mata Kuliah';

            final dateRaw = item['created_at'] ?? item['scanned_at'] ?? item['attended_at'];

            final waktu = dateRaw != null
                ? DateTime.tryParse(dateRaw.toString())?.toLocal()
                : null;

            final tanggal = waktu != null
                ? DateFormat('dd MMMM yyyy', 'id_ID').format(waktu)
                : '-';

            final jam = waktu != null
                ? DateFormat('HH:mm:ss').format(waktu)
                : '-';

            final status =
                item['status']?.toString() ?? 'HADIR';

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: Colors.white,
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(
                  namaMK.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Tanggal: $tanggal\n'
                        'Waktu: $jam\n'
                        'Status: ${status.toUpperCase()}',
                  ),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE4EAFF),
                  child: Icon(
                    Icons.check_circle,
                    color: Color(0xFF3155D9),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
