import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

class AdminUserManagementScreen extends StatefulWidget {
  final AppUser user;
  final String targetRole; // 'mahasiswa' atau 'dosen'

  const AdminUserManagementScreen({
    super.key,
    required this.user,
    this.targetRole = 'mahasiswa',
  });

  @override
  State<AdminUserManagementScreen> createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  final AuthService authService = AuthService();

  List<Map<String, dynamic>> userList = [];
  bool isLoading = true;

  bool get isMahasiswa => widget.targetRole.toLowerCase() == 'mahasiswa';

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    setState(() => isLoading = true);

    try {
      final list = await authService.getUsersByRole(widget.targetRole);

      if (mounted) {
        setState(() {
          userList = list;
          isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showAddUserDialog() {
    final nameController = TextEditingController();
    final nimController = TextEditingController();
    bool isSubmitting = false;
    final primaryColor = Theme.of(context).primaryColor;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            Future<void> submit() async {
              if (nameController.text.trim().isEmpty ||
                  nimController.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Nama dan ${isMahasiswa ? 'NIM' : 'NIP / NIDN'} wajib diisi',
                    ),
                  ),
                );
                return;
              }

              setDialogState(() => isSubmitting = true);

              try {
                await authService.addUser(
                  name: nameController.text.trim(),
                  nim: nimController.text.trim(),
                  role: widget.targetRole,
                );

                if (!dialogCtx.mounted) return;
                Navigator.pop(dialogCtx);

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Berhasil menambah data ${isMahasiswa ? 'Mahasiswa' : 'Dosen'}!',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                  loadUsers();
                }
              } catch (e) {
                if (dialogCtx.mounted) {
                  setDialogState(() => isSubmitting = false);
                  ScaffoldMessenger.of(dialogCtx).showSnackBar(
                    SnackBar(content: Text('Gagal menambah pengguna: $e')),
                  );
                }
              }
            }

            return AlertDialog(
              title: Row(
                children: [
                  Icon(
                    isMahasiswa ? Icons.school : Icons.person_add,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text('Tambah ${isMahasiswa ? 'Mahasiswa' : 'Dosen'}'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nimController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        labelText: isMahasiswa ? 'NIM' : 'NIP / NIDN',
                        prefixIcon: const Icon(Icons.card_membership),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = isMahasiswa ? 'Tambah Data Mahasiswa' : 'Tambah Data Dosen';
    final roleTitle = isMahasiswa ? 'Mahasiswa' : 'Dosen';
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
        actions: [
          IconButton(
            onPressed: showAddUserDialog,
            icon: const Icon(Icons.add),
            tooltip: 'Tambah $roleTitle',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadUsers,
              child: userList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isMahasiswa ? Icons.school_outlined : Icons.person_outline,
                            size: 60,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada data $roleTitle',
                            style: const TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: showAddUserDialog,
                            icon: const Icon(Icons.add),
                            label: Text('Tambah Data $roleTitle'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: userList.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ElevatedButton.icon(
                              onPressed: showAddUserDialog,
                              icon: const Icon(Icons.add),
                              label: Text('Tambah Data $roleTitle Baru'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.all(14),
                              ),
                            ),
                          );
                        }

                        final user = userList[index - 1];
                        final name = user['name'] ?? user['nama'] ?? 'Tanpa Nama';
                        final nim = (user['nim'] ?? user['nip'] ?? '').toString();
                        final email = user['email'] ?? '-';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: primaryColor.withValues(alpha: 0.15),
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              nim.isNotEmpty
                                  ? '${isMahasiswa ? 'NIM' : 'NIP'}: $nim'
                                  : 'Email: $email',
                            ),
                            trailing: Chip(
                              label: Text(
                                roleTitle,
                                style: TextStyle(fontSize: 11, color: primaryColor),
                              ),
                              backgroundColor: primaryColor.withValues(alpha: 0.12),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
