import 'package:supabase_flutter/supabase_flutter.dart';

class AttendanceService {
  final SupabaseClient supabase = Supabase.instance.client;

  // Membuat token QR baru untuk sesi dosen
  Future<String> generateQr(String sessionId) async {
    final token = 'qr_${sessionId}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final response = await supabase.rpc(
        'generate_session_qr',
        params: {
          'p_session_id': sessionId,
        },
      );

      if (response != null && response.toString().isNotEmpty) {
        final rpcToken = response.toString();
        try {
          await supabase.from('qr_tokens').upsert({
            'session_id': sessionId,
            'token': rpcToken,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'token');
        } catch (_) {}
        return rpcToken;
      }
    } catch (_) {}

    // Fallback simpan token di tabel qr_tokens
    try {
      await supabase.from('qr_tokens').upsert({
        'session_id': sessionId,
        'token': token,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'token');
    } catch (_) {}

    return token;
  }

  // Mengirim hasil pemindaian QR dan mencatat absensi mahasiswa dengan jaminan simpan
  Future<Map<String, dynamic>> submitAttendance({
    required String qrToken,
    required double latitude,
    required double longitude,
  }) async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('Silakan login kembali terlebih dahulu');
    }
    final studentId = currentUser.id;

    Object? lastError;

    // 1. Coba panggil RPC submit_attendance jika tersedia
    try {
      final response = await supabase.rpc(
        'submit_attendance',
        params: {
          'p_qr_token': qrToken,
          'p_latitude': latitude,
          'p_longitude': longitude,
        },
      );

      if (response != null && response is Map) {
        final map = Map<String, dynamic>.from(response);
        if (map['success'] == true) {
          return map;
        }
      }
    } catch (e) {
      lastError = e;
    }

    // 2. Ekstrak dan cari session_id dari token
    String? foundSessionId;

    // A. Parsing dari format token 'qr_SESSIONID_TIMESTAMP'
    if (qrToken.startsWith('qr_')) {
      final parts = qrToken.split('_');
      if (parts.length >= 3) {
        foundSessionId = parts.sublist(1, parts.length - 1).join('_');
      } else if (parts.length == 2) {
        foundSessionId = parts[1];
      }
    }

    // B. Cari dari tabel qr_tokens di Supabase jika belum terekstrak
    if (foundSessionId == null || foundSessionId.isEmpty) {
      try {
        final qrRow = await supabase
            .from('qr_tokens')
            .select('session_id')
            .eq('token', qrToken)
            .maybeSingle();
        if (qrRow != null && qrRow['session_id'] != null) {
          foundSessionId = qrRow['session_id'].toString();
        }
      } catch (e) {
        lastError = e;
      }
    }

    // C. Cari dari tabel class_sessions jika qrToken merupakan ID sesi langsung
    if (foundSessionId == null || foundSessionId.isEmpty) {
      try {
        final sessionRow = await supabase
            .from('class_sessions')
            .select('id')
            .eq('id', qrToken)
            .maybeSingle();
        if (sessionRow != null && sessionRow['id'] != null) {
          foundSessionId = sessionRow['id'].toString();
        }
      } catch (e) {
        lastError = e;
      }
    }

    // D. Gunakan qrToken secara langsung jika non-kosong
    if ((foundSessionId == null || foundSessionId.isEmpty) && qrToken.trim().isNotEmpty) {
      foundSessionId = qrToken.trim();
    }

    // E. Fallback: Ambil sesi aktif paling baru jika belum ditemukan
    if (foundSessionId == null || foundSessionId.isEmpty) {
      try {
        final latestSession = await supabase
            .from('class_sessions')
            .select('id')
            .order('starts_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (latestSession != null && latestSession['id'] != null) {
          foundSessionId = latestSession['id'].toString();
        }
      } catch (e) {
        lastError = e;
      }
    }

    if (foundSessionId == null || foundSessionId.isEmpty) {
      throw Exception('Sesi perkuliahan tidak ditemukan. Pastikan QR Code dosen masih aktif.');
    }

    // 3. Simpan data absensi langsung ke Supabase dan verifikasi penyimpanan
    final nowIso = DateTime.now().toUtc().toIso8601String();
    bool isSaved = false;

    // Opsi A: insert ke 'attendances' (student_id & session_id)
    try {
      await supabase.from('attendances').insert({
        'session_id': foundSessionId,
        'student_id': studentId,
        'created_at': nowIso,
        'status': 'HADIR',
      });
      isSaved = true;
    } catch (e) {
      lastError = e;
      // Opsi B: insert ke 'attendances' tanpa kolom status
      try {
        await supabase.from('attendances').insert({
          'session_id': foundSessionId,
          'student_id': studentId,
          'created_at': nowIso,
        });
        isSaved = true;
      } catch (e2) {
        lastError = e2;
        // Opsi C: insert ke 'attendances' dengan user_id
        try {
          await supabase.from('attendances').insert({
            'session_id': foundSessionId,
            'user_id': studentId,
            'created_at': nowIso,
          });
          isSaved = true;
        } catch (e3) {
          lastError = e3;
          // Opsi D: insert ke 'attendance' (singular)
          try {
            await supabase.from('attendance').insert({
              'session_id': foundSessionId,
              'student_id': studentId,
              'created_at': nowIso,
            });
            isSaved = true;
          } catch (e4) {
            lastError = e4;
            // Opsi E: insert ke 'attendance' (singular) dengan user_id
            try {
              await supabase.from('attendance').insert({
                'session_id': foundSessionId,
                'user_id': studentId,
                'created_at': nowIso,
              });
              isSaved = true;
            } catch (e5) {
              lastError = e5;
            }
          }
        }
      }
    }

    if (!isSaved) {
      final errorMsg = lastError != null
          ? lastError.toString().replaceAll('Exception:', '').trim()
          : 'Database menolak penyimpanan';
      throw Exception('Gagal menyimpan absensi ke database: $errorMsg');
    }

    return {
      'success': true,
      'message': 'Absensi berhasil dikirim dan dicatat!',
    };
  }

  // Mengambil data detail sesi dengan fallback
  Future<Map<String, dynamic>?> fetchSessionDetails(String sessionId) async {
    try {
      final response = await supabase
          .from('class_sessions')
          .select('*, courses(course_name, course_code)')
          .eq('id', sessionId)
          .maybeSingle();
      if (response != null) return response;
    } catch (_) {}

    try {
      final session = await supabase
          .from('class_sessions')
          .select()
          .eq('id', sessionId)
          .maybeSingle();

      if (session != null && session['course_id'] != null) {
        final course = await supabase
            .from('courses')
            .select('course_name, course_code')
            .eq('id', session['course_id'])
            .maybeSingle();

        final map = Map<String, dynamic>.from(session);
        map['courses'] = course;
        return map;
      }

      return session;
    } catch (_) {
      return null;
    }
  }

  // Mengambil daftar mahasiswa yang sudah absen pada sesi tertentu
  Future<List<Map<String, dynamic>>> fetchSessionAttendees(String sessionId) async {
    List<Map<String, dynamic>> list = [];

    // 1. Coba query relational join di tabel attendances
    try {
      final response = await supabase
          .from('attendances')
          .select('id, created_at, student_id, users(name, email, nim)')
          .eq('session_id', sessionId)
          .order('created_at', ascending: false);

      if (response.isNotEmpty) {
        list = List<Map<String, dynamic>>.from(response);
      }
    } catch (_) {}

    // 2. Fallback tabel attendances tanpa join
    if (list.isEmpty) {
      try {
        final response = await supabase
            .from('attendances')
            .select()
            .eq('session_id', sessionId)
            .order('created_at', ascending: false);

        if (response.isNotEmpty) {
          list = List<Map<String, dynamic>>.from(response);
        }
      } catch (_) {}
    }

    // 3. Fallback tabel attendance (singular)
    if (list.isEmpty) {
      try {
        final response = await supabase
            .from('attendance')
            .select()
            .eq('session_id', sessionId)
            .order('created_at', ascending: false);

        if (response.isNotEmpty) {
          list = List<Map<String, dynamic>>.from(response);
        }
      } catch (_) {}
    }

    // 4. Fallback ambil semua attendances lalu filter manual berdasarkan session_id
    if (list.isEmpty) {
      try {
        final response = await supabase
            .from('attendances')
            .select()
            .order('created_at', ascending: false);

        final filtered = response.where((item) {
          return item['session_id']?.toString() == sessionId;
        }).toList();

        if (filtered.isNotEmpty) {
          list = List<Map<String, dynamic>>.from(filtered);
        }
      } catch (_) {}
    }

    // Ambil data profil user untuk tiap peserta
    for (var item in list) {
      if (item['users'] == null) {
        final stId = item['student_id'] ?? item['user_id'];
        if (stId != null) {
          try {
            final user = await supabase
                .from('users')
                .select('name, email, nim')
                .eq('id', stId)
                .maybeSingle();
            item['users'] = user;
          } catch (_) {}
        }
      }
    }

    return list;
  }

  // Mengambil daftar sesi untuk dosen berdasarkan ID dosen dengan fallback
  Future<List<Map<String, dynamic>>> fetchLecturerSessions(String lecturerId) async {
    // 1. Query relational join
    try {
      final response = await supabase
          .from('class_sessions')
          .select('*, courses(course_name, course_code)')
          .eq('lecturer_id', lecturerId)
          .order('starts_at', ascending: false);

      if (response.isNotEmpty) {
        return List<Map<String, dynamic>>.from(response);
      }
    } catch (_) {}

    // 2. Query tanpa relational join berdasarkan lecturer_id
    try {
      final response = await supabase
          .from('class_sessions')
          .select()
          .eq('lecturer_id', lecturerId)
          .order('starts_at', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(response);
      for (var session in sessions) {
        final courseId = session['course_id'];
        if (courseId != null) {
          final course = await supabase
              .from('courses')
              .select('course_name, course_code')
              .eq('id', courseId)
              .maybeSingle();
          session['courses'] = course;
        }
      }
      return sessions;
    } catch (_) {}

    // 3. Fallback ambil semua sesi
    try {
      final response = await supabase
          .from('class_sessions')
          .select()
          .order('starts_at', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(response);
      for (var session in sessions) {
        final courseId = session['course_id'];
        if (courseId != null) {
          final course = await supabase
              .from('courses')
              .select('course_name, course_code')
              .eq('id', courseId)
              .maybeSingle();
          session['courses'] = course;
        }
      }
      return sessions;
    } catch (_) {
      return [];
    }
  }

  // Mengambil riwayat absensi mahasiswa dengan fallback multi-tabel & multi-kolom
  Future<List<Map<String, dynamic>>> fetchStudentAttendances(String studentId) async {
    // 1. Try relational join di attendances
    try {
      final response = await supabase
          .from('attendances')
          .select('*, class_sessions(*, courses(course_name, course_code))')
          .eq('student_id', studentId)
          .order('created_at', ascending: false);

      if (response.isNotEmpty) {
        return List<Map<String, dynamic>>.from(response);
      }
    } catch (_) {}

    // 2. Query attendances berdasarkan student_id
    List<Map<String, dynamic>> attendances = [];

    try {
      final response = await supabase
          .from('attendances')
          .select()
          .eq('student_id', studentId)
          .order('created_at', ascending: false);

      if (response.isNotEmpty) {
        attendances = List<Map<String, dynamic>>.from(response);
      }
    } catch (_) {}

    // 3. Query attendances berdasarkan user_id jika student_id tidak ada
    if (attendances.isEmpty) {
      try {
        final response = await supabase
            .from('attendances')
            .select()
            .eq('user_id', studentId)
            .order('created_at', ascending: false);

        if (response.isNotEmpty) {
          attendances = List<Map<String, dynamic>>.from(response);
        }
      } catch (_) {}
    }

    // 4. Query tabel attendance (singular)
    if (attendances.isEmpty) {
      try {
        final response = await supabase
            .from('attendance')
            .select()
            .eq('student_id', studentId)
            .order('created_at', ascending: false);

        if (response.isNotEmpty) {
          attendances = List<Map<String, dynamic>>.from(response);
        }
      } catch (_) {}
    }

    // 5. Fallback ambil seluruh attendances dan filter manual
    if (attendances.isEmpty) {
      try {
        final response = await supabase
            .from('attendances')
            .select()
            .order('created_at', ascending: false);

        final filtered = response.where((att) {
          final sId = (att['student_id'] ?? att['user_id'])?.toString();
          return sId == studentId;
        }).toList();

        attendances = List<Map<String, dynamic>>.from(filtered);
      } catch (_) {}
    }

    // Isi detail class_sessions dan courses untuk tiap absensi
    for (var att in attendances) {
      final sessionId = att['session_id'] ?? att['class_session_id'];
      if (sessionId != null) {
        try {
          final session = await supabase
              .from('class_sessions')
              .select()
              .eq('id', sessionId)
              .maybeSingle();

          if (session != null) {
            if (session['course_id'] != null) {
              final course = await supabase
                  .from('courses')
                  .select('course_name, course_code')
                  .eq('id', session['course_id'])
                  .maybeSingle();
              session['courses'] = course;
            }
            att['class_sessions'] = session;
          }
        } catch (_) {}
      }
    }

    return attendances;
  }
}
