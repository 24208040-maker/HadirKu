class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String nim;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.nim = '',
  });

  factory AppUser.fromMap(
    String uid,
    Map<String, dynamic>? data,
  ) {
    if (data == null) {
      return AppUser(
        uid: uid,
        name: 'Pengguna',
        email: '',
        role: 'mahasiswa',
        nim: '',
      );
    }
    return AppUser(
      uid: uid,
      name: data['name'] ?? data['nama'] ?? 'Pengguna',
      email: data['email'] ?? '',
      role: (data['role'] ?? 'mahasiswa').toString().toLowerCase().trim(),
      nim: (data['nim'] ?? data['nip'] ?? '').toString(),
    );
  }
}
