import 'lecturer_qr_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'qr_session_screen.dart';

class LecturerSessionScreen extends StatefulWidget {
  const LecturerSessionScreen({super.key});

  @override
  State<LecturerSessionScreen> createState() =>
      _LecturerSessionScreenState();
}

class _LecturerSessionScreenState
    extends State<LecturerSessionScreen> {
  final supabase = Supabase.instance.client;

  final List<String> defaultCourses = [
    'Pemrograman Mobile',
    'Algoritma & Pemrograman',
    'Basis Data',
    'Jaringan Komputer',
    'Sistem Informasi',
    'Kecerdasan Buatan',
    'Rekayasa Perangkat Lunak',
    'Keamanan Informasi',
    'Interaksi Manusia & Komputer',
  ];

  List<String> courseList = [];
  String? selectedCourse;

  int meetingNumber = 1;

  DateTime startsAt = DateTime.now();
  DateTime endsAt = DateTime.now().add(
    const Duration(hours: 2),
  );

  bool loading = false;
  bool loadingCourses = true;

  @override
  void initState() {
    super.initState();
    fetchCourses();
  }

  // =====================================================
  // MENGAMBIL DAFTAR MATA KULIAH
  // =====================================================

  Future<void> fetchCourses() async {
    try {
      final response = await supabase
          .from('courses')
          .select('course_name')
          .order('course_name', ascending: true);

      final dbCourses = List<Map<String, dynamic>>.from(response)
          .map((e) => e['course_name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();

      final combined = {
        ...defaultCourses,
        ...dbCourses,
      }.toList();

      if (!mounted) return;

      setState(() {
        courseList = combined;
        selectedCourse =
        combined.isNotEmpty ? combined.first : null;
        loadingCourses = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        courseList = defaultCourses;
        selectedCourse = defaultCourses.first;
        loadingCourses = false;
      });
    }
  }

  // =====================================================
  // MEMILIH TANGGAL DAN WAKTU
  // =====================================================

  Future<void> selectDateTime(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? startsAt : endsAt,
      firstDate: DateTime.now().subtract(
        const Duration(days: 1),
      ),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        isStart ? startsAt : endsAt,
      ),
    );

    if (time == null || !mounted) return;

    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        startsAt = value;
      } else {
        endsAt = value;
      }
    });
  }

  // =====================================================
  // MEMBUAT SESI PERKULIAHAN DAN QR CODE
  // =====================================================

  Future<void> createSession() async {
    // Validasi mata kuliah
    if (selectedCourse == null || selectedCourse!.isEmpty) {
      showMessage(
        'Silakan pilih mata kuliah terlebih dahulu',
      );
      return;
    }

    // Validasi waktu
    if (!endsAt.isAfter(startsAt)) {
      showMessage(
        'Waktu selesai harus setelah waktu mulai',
      );
      return;
    }

    // Validasi login dosen
    final user = supabase.auth.currentUser;

    if (user == null) {
      showMessage('Silakan login kembali');
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final courseName = selectedCourse!;

      // Membuat kode mata kuliah
      final cleanCourseCode = courseName
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
          .toUpperCase();

      final coursePrefix = cleanCourseCode.isEmpty
          ? 'COURSE'
          : cleanCourseCode.substring(
        0,
        cleanCourseCode.length > 5
            ? 5
            : cleanCourseCode.length,
      );

      final courseCode = 'MK-$coursePrefix';

      // -------------------------------------------------
      // 1. MENCARI ATAU MEMBUAT MATA KULIAH
      // -------------------------------------------------

      dynamic courseId;

      try {
        final existingCourse = await supabase
            .from('courses')
            .select('id')
            .eq('course_name', courseName)
            .limit(1)
            .maybeSingle();

        if (existingCourse != null && existingCourse['id'] != null) {
          courseId = existingCourse['id'];
        } else {
          final insertedCourse = await supabase
              .from('courses')
              .insert({
            'course_code': courseCode,
            'course_name': courseName,
            'lecturer_id': user.id,
          })
              .select('id')
              .maybeSingle();

          courseId = insertedCourse?['id'];
        }
      } catch (_) {}

      // Fallback jika id mata kuliah belum didapat
      if (courseId == null) {
        try {
          final anyCourse = await supabase
              .from('courses')
              .select('id')
              .limit(1)
              .maybeSingle();
          courseId = anyCourse?['id'];
        } catch (_) {}
      }

      // -------------------------------------------------
      // 2. MENYIAPKAN PAYLOAD SESI
      // -------------------------------------------------

      final basePayload = <String, dynamic>{
        'lecturer_id': user.id,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        'latitude': 0.0,
        'longitude': 0.0,
        'radius_m': 999999,
        'is_active': true,
      };

      if (courseId != null) {
        basePayload['course_id'] = courseId;
      }

      // -------------------------------------------------
      // 3. MENYIMPAN SESI KE DATABASE (DENGAN FALLBACK KHUSUS PGRST204)
      // -------------------------------------------------

      Map<String, dynamic>? sessionResult;

      // Coba simpan dengan kolom meeting_number jika kolom tersedia di skema DB
      try {
        final payloadWithMeeting = Map<String, dynamic>.from(basePayload);
        payloadWithMeeting['meeting_number'] = meetingNumber;

        sessionResult = await supabase
            .from('class_sessions')
            .insert(payloadWithMeeting)
            .select('id')
            .maybeSingle();
      } catch (e) {
        // Jika skema DB belum memiliki kolom meeting_number (PGRST204), gunakan basePayload
        try {
          sessionResult = await supabase
              .from('class_sessions')
              .insert(basePayload)
              .select('id')
              .maybeSingle();
        } catch (e2) {
          throw Exception('Gagal menyimpan sesi perkuliahan: $e2');
        }
      }

      final createdSessionId = sessionResult?['id']?.toString();

      if (createdSessionId == null || createdSessionId.isEmpty) {
        throw Exception('ID sesi tidak berhasil dibuat oleh database.');
      }

      // -------------------------------------------------
      // 4. MEMBUKA HALAMAN QR ABSENSI
      // -------------------------------------------------

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QRSessionScreen(
            sessionId: createdSessionId,
            courseName: courseName,
            courseCode: courseCode,
            meetingNumber: meetingNumber,
            startsAt: startsAt,
            endsAt: endsAt,
          ),
        ),
      );
    } catch (e) {
      showMessage(
        'Gagal membuat sesi: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // =====================================================
  // MENAMPILKAN PESAN
  // =====================================================

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // =====================================================
  // FORMAT TANGGAL DAN WAKTU
  // =====================================================

  String formatDateTime(DateTime value) {
    return '${value.day}/${value.month}/${value.year} '
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  // =====================================================
  // TAMPILAN APLIKASI
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buat Sesi Perkuliahan',
        ),
      ),

      body: loadingCourses
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // BOX 1: INFORMASI MATA KULIAH
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: primaryColor.withValues(alpha: 0.15)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.book_outlined, color: primaryColor, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Informasi Mata Kuliah',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  // PILIH MATA KULIAH
                  DropdownButtonFormField<String>(
                    initialValue: selectedCourse,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Mata Kuliah',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.menu_book),
                    ),
                    items: courseList.map((course) {
                      return DropdownMenuItem<String>(
                        value: course,
                        child: Text(course),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedCourse = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 15),

                  // PILIH NOMOR PERTEMUAN
                  DropdownButtonFormField<int>(
                    initialValue: meetingNumber,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Pertemuan Ke-',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.pin),
                    ),
                    items: List.generate(
                      16,
                          (index) => index + 1,
                    ).map((number) {
                      return DropdownMenuItem<int>(
                        value: number,
                        child: Text(
                          'Pertemuan ke-$number',
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          meetingNumber = value;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // BOX 2: WAKTU & JADWAL PERKULIAHAN
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: primaryColor.withValues(alpha: 0.15)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule, color: primaryColor, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Jadwal Sesi Perkuliahan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  // WAKTU MULAI
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    tileColor: primaryColor.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    title: const Text(
                      'Waktu Mulai Mata Kuliah',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      formatDateTime(startsAt),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    trailing: Icon(
                      Icons.calendar_month,
                      color: primaryColor,
                    ),
                    onTap: () => selectDateTime(true),
                  ),

                  const SizedBox(height: 10),

                  // WAKTU SELESAI
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    tileColor: primaryColor.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    title: const Text(
                      'Waktu Selesai Mata Kuliah',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      formatDateTime(endsAt),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    trailing: Icon(
                      Icons.calendar_month,
                      color: primaryColor,
                    ),
                    onTap: () => selectDateTime(false),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          // TOMBOL BUAT SESI DAN QR
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: loading ? null : createSession,
              icon: loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.qr_code),
              label: Text(
                loading
                    ? 'Membuat sesi...'
                    : 'Buat Sesi dan QR',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
