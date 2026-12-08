import 'package:flutter/material.dart';

import '../models/app_user.dart';
import 'dashboards.dart';

class RoleRouter extends StatelessWidget {
  final AppUser user;

  const RoleRouter({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final role = user.role.toLowerCase().trim();

    if (role.contains('mahasiswa') || role == 'student') {
      return MahasiswaDashboard(user: user);
    } else if (role.contains('dosen') || role == 'lecturer') {
      return DosenDashboard(user: user);
    } else if (role.contains('admin')) {
      return AdminDashboard(user: user);
    } else {
      // Default fallback jika role belum diset, default ke MahasiswaDashboard agar tidak terjebak di layar error
      return MahasiswaDashboard(user: user);
    }
  }
}
