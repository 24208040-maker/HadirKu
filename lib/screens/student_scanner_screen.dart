import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/attendance_service.dart';

class StudentScannerScreen extends StatefulWidget {
  const StudentScannerScreen({super.key});

  @override
  State<StudentScannerScreen> createState() =>
      _StudentScannerScreenState();
}

class _StudentScannerScreenState
    extends State<StudentScannerScreen> {
  final AttendanceService service = AttendanceService();

  final MobileScannerController scannerController =
  MobileScannerController();

  bool isProcessing = false;
  bool attendanceSuccess = false;

  String message = 'Arahkan kamera ke QR Code dosen';

  Future<void> processQr(String token) async {
    if (isProcessing || attendanceSuccess) return;

    setState(() {
      isProcessing = true;
      message = 'Memeriksa QR Code...';
    });

    await scannerController.stop();

    try {
      final result = await service.submitAttendance(
        qrToken: token,
        latitude: 0.0,
        longitude: 0.0,
      );

      if (!mounted) return;

      setState(() {
        attendanceSuccess = true;
        message = result['message'] ?? 'Absensi berhasil dikirim!';
      });
    } catch (e) {
      if (!mounted) return;

      final cleanError = e.toString().replaceAll('Exception:', '').trim();

      setState(() {
        attendanceSuccess = false;
        message = cleanError;
      });

      await scannerController.start();
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Absensi'),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: MobileScanner(
              controller: scannerController,
              onDetect: (capture) {
                if (isProcessing || attendanceSuccess) return;

                final barcode = capture.barcodes.first;
                final token = barcode.rawValue;

                if (token != null && token.isNotEmpty) {
                  processQr(token);
                }
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isProcessing)
                      const CircularProgressIndicator()
                    else if (attendanceSuccess)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 45,
                      ),

                    const SizedBox(height: 12),

                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 15),

                    if (attendanceSuccess)
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Selesai'),
                      )
                    else if (!isProcessing)
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            message =
                            'Arahkan kamera ke QR Code dosen';
                          });
                        },
                        child: const Text('Coba Pindai Lagi'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
