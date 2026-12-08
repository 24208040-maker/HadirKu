
import 'package:flutter_test/flutter_test.dart';
import 'package:hadirku_absensi/models/app_user.dart';

void main() {
  test('Memeriksa data pengguna mahasiswa', () {
    final user = AppUser.fromMap(
      'user-001',
      {
        'name': 'Mahasiswa Demo',
        'email': 'mahasiswa@unima.ac.id',
        'role': 'mahasiswa',
      },
    );

    expect(user.name, 'Mahasiswa Demo');
    expect(user.role, 'mahasiswa');
  });
}
