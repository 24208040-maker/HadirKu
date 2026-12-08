import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class AuthService {
  final supabase = Supabase.instance.client;

  Future<AppUser> signIn(
    String email,
    String password,
  ) async {
    final response = await supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user;

    if (user == null) {
      throw Exception('Login gagal');
    }

    Map<String, dynamic>? profile;

    try {
      // 1. Cari profil di tabel users berdasarkan ID
      profile = await supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      // 2. Jika tidak ditemukan berdasarkan ID, cari berdasarkan email
      if (profile == null && user.email != null) {
        profile = await supabase
            .from('users')
            .select()
            .eq('email', user.email!)
            .maybeSingle();
      }
    } catch (_) {
      // Abaikan error database jika query gagal, gunakan fallback auth metadata
    }

    if (profile != null) {
      return AppUser.fromMap(user.id, profile);
    }

    // Fallback jika profil belum ada di tabel public.users
    final metadata = user.userMetadata ?? {};
    final role = (metadata['role'] ?? 'mahasiswa').toString().toLowerCase().trim();
    final name = (metadata['name'] ?? user.email?.split('@').first ?? 'Mahasiswa').toString();
    final nim = (metadata['nim'] ?? '').toString();

    // Buat/Upsert otomatis baris profil di tabel public.users agar berikutnya tersedia
    try {
      await supabase.from('users').upsert({
        'id': user.id,
        'name': name,
        'email': user.email ?? email,
        'role': role,
        'nim': nim,
      });
    } catch (_) {}

    return AppUser(
      uid: user.id,
      name: name,
      email: user.email ?? email.trim(),
      role: role,
      nim: nim,
    );
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  // Khusus Admin: Menambah data pengguna baru (Mahasiswa atau Dosen)
  Future<void> addUser({
    required String name,
    required String role, // 'mahasiswa' atau 'dosen'
    String nim = '',
    String? email,
    String? password,
  }) async {
    final trimmedRole = role.toLowerCase().trim();
    final cleanNim = nim.trim();
    final cleanName = name.trim();

    final userEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : '${cleanNim.isNotEmpty ? cleanNim : cleanName.replaceAll(' ', '').toLowerCase()}@${trimmedRole == 'mahasiswa' ? 'student.hadirku.id' : 'dosen.hadirku.id'}';

    final userPassword = (password != null && password.isNotEmpty)
        ? password
        : (cleanNim.isNotEmpty ? cleanNim : '123456');

    try {
      // Coba auth sign up terlebih dahulu
      final authResponse = await supabase.auth.signUp(
        email: userEmail,
        password: userPassword,
        data: {'name': cleanName, 'role': trimmedRole, 'nim': cleanNim},
      );

      final uid = authResponse.user?.id;
      if (uid != null) {
        await supabase.from('users').upsert({
          'id': uid,
          'name': cleanName,
          'email': userEmail,
          'role': trimmedRole,
          'nim': cleanNim,
        });
      } else {
        await supabase.from('users').insert({
          'name': cleanName,
          'email': userEmail,
          'role': trimmedRole,
          'nim': cleanNim,
        });
      }
    } catch (e) {
      // Jika auth signup gagal/dibatasi, insert langsung ke tabel public.users
      await supabase.from('users').insert({
        'name': cleanName,
        'email': userEmail,
        'role': trimmedRole,
        'nim': cleanNim,
      });
    }
  }

  // Mengambil daftar pengguna berdasarkan role ('mahasiswa' atau 'dosen')
  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    final searchRole = role.toLowerCase().trim();
    try {
      final response = await supabase
          .from('users')
          .select()
          .ilike('role', searchRole)
          .order('name', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      try {
        final response = await supabase
            .from('users')
            .select()
            .order('name', ascending: true);
        final filtered = response.where((u) {
          final r = (u['role'] ?? '').toString().toLowerCase();
          return r == searchRole;
        }).toList();
        return List<Map<String, dynamic>>.from(filtered);
      } catch (_) {
        return [];
      }
    }
  }
}
