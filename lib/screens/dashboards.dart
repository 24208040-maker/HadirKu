import 'package:flutter/material.dart';

import '../main.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'student_scanner_screen.dart';
import 'lecturer_session_screen.dart';
import 'attendance_history_screen.dart';
import 'admin_user_management_screen.dart';

class MahasiswaDashboard extends StatelessWidget {
  final AppUser user;

  const MahasiswaDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    String studentName = user.name.trim();

    if (studentName.toLowerCase() == 'mahasiswa demo' ||
        studentName == 'Pengguna' ||
        studentName.isEmpty) {
      if (user.email.isNotEmpty && user.email.contains('@')) {
        final emailPrefix = user.email.split('@').first;
        studentName = emailPrefix[0].toUpperCase() + emailPrefix.substring(1);
      } else {
        studentName = 'Mahasiswa';
      }
    }

    return BaseDashboard(
      user: user,
      title: 'Dashboard Mahasiswa',
      subtitle: 'Selamat Datang $studentName! 👋',
      icon: Icons.school,
      isStudent: true,
    );
  }
}

class DosenDashboard extends StatelessWidget {
  final AppUser user;

  const DosenDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return BaseDashboard(
      user: user,
      title: 'Dashboard Dosen',
      subtitle: 'Selamat Datang Dosen! 👋',
      icon: Icons.person,
      isLecturer: true,
    );
  }
}

class AdminDashboard extends StatelessWidget {
  final AppUser user;

  const AdminDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return BaseDashboard(
      user: user,
      title: 'Dashboard Admin',
      subtitle: 'Selamat Datang Admin! 👋',
      icon: Icons.admin_panel_settings,
    );
  }
}

class BaseDashboard extends StatelessWidget {
  final AppUser user;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isStudent;
  final bool isLecturer;

  const BaseDashboard({
    super.key,
    required this.user,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isStudent = false,
    this.isLecturer = false,
  });

  Future<void> logout(BuildContext context) async {
    try {
      await AuthService().signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal keluar: $e')),
      );
    }
  }

  Widget buildFeatureBox({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final primaryColor = Theme.of(context).primaryColor;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: primaryColor.withValues(alpha: 0.15)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildStudentMenu(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildFeatureBox(
          context: context,
          title: 'Pemindaian QR Absensi',
          subtitle: 'Pindai QR Code dosen untuk mencatat kehadiran',
          icon: Icons.qr_code_scanner,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const StudentScannerScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        buildFeatureBox(
          context: context,
          title: 'Riwayat Kehadiran',
          subtitle: 'Lihat catatan riwayat absensi perkuliahan',
          icon: Icons.history,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AttendanceHistoryScreen(user: user),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget buildLecturerMenu(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildFeatureBox(
          context: context,
          title: 'Buat QR Absensi Mahasiswa',
          subtitle: 'Buat sesi perkuliahan baru, atur jam MK, dan tampilkan QR',
          icon: Icons.qr_code_2,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const LecturerSessionScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        buildFeatureBox(
          context: context,
          title: 'Riwayat Kehadiran',
          subtitle: 'Lihat rekap & daftar kehadiran mahasiswa per pertemuan',
          icon: Icons.history_edu,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AttendanceHistoryScreen(user: user),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget buildAdminMenu(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildFeatureBox(
          context: context,
          title: 'Tambah Data Mahasiswa',
          subtitle: 'Menambah & mengelola daftar akun mahasiswa',
          icon: Icons.school,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminUserManagementScreen(
                  user: user,
                  targetRole: 'mahasiswa',
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        buildFeatureBox(
          context: context,
          title: 'Tambah Data Dosen',
          subtitle: 'Menambah & mengelola daftar akun dosen',
          icon: Icons.person,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminUserManagementScreen(
                  user: user,
                  targetRole: 'dosen',
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, currentMode, child) {
              final isDark = currentMode == ThemeMode.dark;
              return IconButton(
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                onPressed: () {
                  themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
                },
              );
            },
          ),
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Kartu Profil Pengguna (Box Header)
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: primaryColor,
                    child: Icon(
                      icon,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (user.email.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      user.email,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          // Header Seksyen Fitur Utama
          Row(
            children: [
              Icon(Icons.grid_view, color: primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Menu & Fitur Utama',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // Box Fitur Utama Sesuai Role
          if (isStudent)
            buildStudentMenu(context)
          else if (isLecturer)
            buildLecturerMenu(context)
          else
            buildAdminMenu(context),
        ],
      ),
    );
  }
}
