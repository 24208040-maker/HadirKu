
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class QRSessionScreen extends StatefulWidget {
  final String sessionId;
  final String courseName;
  final String courseCode;
  final int meetingNumber;
  final DateTime startsAt;
  final DateTime endsAt;

  const QRSessionScreen({
    super.key,
    required this.sessionId,
    required this.courseName,
    required this.courseCode,
    required this.meetingNumber,
    required this.startsAt,
    required this.endsAt,
  });

  @override
  State<QRSessionScreen> createState() => _QRSessionScreenState();
}

class _QRSessionScreenState extends State<QRSessionScreen> {
  final supabase = Supabase.instance.client;

  Timer? timer;

  String? qrToken;
  int countdown = 30;

  bool isLoading = false;
  bool isRefreshing = false;
  bool isActive = true;

  static const Color primaryColor = Color(0xFF3155D9);

  @override
  void initState() {
    super.initState();
    generateQR();
  }

  Future<void> generateQR() async {
    if (isRefreshing || !isActive) return;

    setState(() {
      isRefreshing = true;
    });

    try {
      final result = await supabase.rpc(
        'generate_session_qr',
        params: {
          'p_session_id': widget.sessionId,
        },
      );

      if (!mounted) return;

      String token;

      if (result is String) {
        token = result;
      } else if (result is Map) {
        token = result['qr_token']?.toString() ??
            result['token']?.toString() ??
            '';
      } else {
        token = result.toString();
      }

      if (token.isEmpty || token == 'null') {
        throw Exception('Token QR tidak ditemukan dari server.');
      }

      setState(() {
        qrToken = token;
        countdown = 30;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat QR: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isRefreshing = false;
        });
      }
    }
  }

  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted || !isActive || isRefreshing) return;

        if (countdown > 1) {
          setState(() {
            countdown--;
          });
        } else {
          generateQR();
        }
      },
    );
  }

  Future<void> endSession() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akhiri Sesi Absensi?'),
        content: const Text(
          'Mahasiswa tidak dapat melakukan absensi '
              'menggunakan QR ini setelah sesi diakhiri.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('AKHIRI SESI'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      isLoading = true;
    });

    try {
      await supabase
          .from('class_sessions')
          .update({
        'is_active': false,
        'qr_token': null,
        'qr_expires_at': null,
      })
          .eq('id', widget.sessionId);

      timer?.cancel();

      if (!mounted) return;

      setState(() {
        isActive = false;
        qrToken = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi perkuliahan berhasil diakhiri.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengakhiri sesi: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FD),
      appBar: AppBar(
        title: const Text('QR Absensi Dosen'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : endSession,
            icon: const Icon(Icons.stop_circle_outlined),
            tooltip: 'Akhiri sesi',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Card(
                    elevation: 2,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          const Text(
                            'INFORMASI PERKULIAHAN',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.courseName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Kode: ${widget.courseCode}'),
                          Text('Pertemuan ke-${widget.meetingNumber}'),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Tanggal'),
                              Text(formatDate(widget.startsAt)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Waktu'),
                              Text(
                                '${formatTime(widget.startsAt)} - '
                                    '${formatTime(widget.endsAt)}',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Card(
                    color: Colors.white,
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'KODE QR ABSENSI',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (qrToken != null && isActive)
                            QrImageView(
                              data: qrToken!,
                              size: 240,
                              backgroundColor: Colors.white,
                            )
                          else
                            SizedBox(
                              height: 240,
                              child: Center(
                                child: isRefreshing
                                    ? const CircularProgressIndicator()
                                    : const Icon(
                                  Icons.qr_code_2,
                                  size: 150,
                                  color: Colors.grey,
                                ),
                              ),
                            ),

                          const SizedBox(height: 20),

                          Text(
                            'QR diperbarui dalam:',
                            style: TextStyle(
                              color: Colors.grey.shade700,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            '00:${countdown.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),

                          const SizedBox(height: 12),

                          const Text(
                            'Setiap QR memiliki masa berlaku 30 detik.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed:
                    isRefreshing || isLoading ? null : generateQR,
                    icon: const Icon(Icons.refresh),
                    label: const Text('PERBARUI QR SEKARANG'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : endSession,
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: const Text('AKHIRI SESI ABSENSI'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
