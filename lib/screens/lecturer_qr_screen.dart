
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  final MobileScannerController controller =
  MobileScannerController();

  final supabase = Supabase.instance.client;

  bool isProcessing = false;
  bool isSuccess = false;

  String statusMessage =
      'Arahkan kamera ke Kode QR dosen.';

  static const Color primaryColor = Color(0xFF3155D9);
  static const Color backgroundColor = Color(0xFFF2F5FD);

  Future<Position> ambilLokasi() async {
    bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('GPS perangkat belum aktif.');
    }

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Izin lokasi belum diberikan.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Aktifkan melalui pengaturan perangkat.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<void> validateQR(String token) async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
      statusMessage = 'Mengambil lokasi GPS...';
    });

    try {
      await controller.stop();

      final position = await ambilLokasi();

      if (!mounted) return;

      setState(() {
        statusMessage = 'Memvalidasi QR absensi...';
      });

      final result = await supabase.rpc(
        'submit_attendance',
        params: {
          'p_qr_token': token,
          'p_latitude': position.latitude,
          'p_longitude': position.longitude,
        },
      );

      if (!mounted) return;

      final data = Map<String, dynamic>.from(result as Map);

      final success = data['success'] == true;
      final message =
          data['message']?.toString() ?? 'Respons tidak dikenali.';

      if (success) {
        setState(() {
          isSuccess = true;
          statusMessage = message;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
          ),
        );

        await Future.delayed(
          const Duration(milliseconds: 1000),
        );

        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        throw Exception(message);
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isProcessing = false;
        statusMessage = error.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(statusMessage),
          backgroundColor: Colors.red,
        ),
      );

      await controller.start();
    }
  }

  Future<void> pindaiUlang() async {
    if (isProcessing || isSuccess) return;

    setState(() {
      statusMessage =
      'Arahkan kamera ke Kode QR dosen.';
    });

    await controller.start();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Pemindaian QR Absensi'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          const SizedBox(height: 18),

          const Text(
            'Pindai Kode QR Perkuliahan',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Arahkan kamera ke Kode QR yang ditampilkan dosen.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
          ),

          const SizedBox(height: 22),

          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: controller,
                    fit: BoxFit.cover,
                    onDetect: (capture) {
                      if (isProcessing || isSuccess) return;

                      if (capture.barcodes.isEmpty) return;

                      final token =
                          capture.barcodes.first.rawValue;

                      if (token != null && token.isNotEmpty) {
                        validateQR(token);
                      }
                    },
                  ),

                  Center(
                    child: Container(
                      width: 245,
                      height: 245,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),

                  if (isProcessing)
                    Container(
                      color: Colors.black45,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSuccess
                        ? Icons.check_circle
                        : Icons.qr_code_scanner,
                    size: 42,
                    color: isSuccess
                        ? Colors.green
                        : const Color(0xFF36A4D8),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    isSuccess
                        ? 'ABSENSI BERHASIL'
                        : isProcessing
                        ? 'SEDANG MEMPROSES'
                        : 'MENUNGGU PEMINDAIAN',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSuccess
                          ? Colors.green
                          : const Color(0xFF36A4D8),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    statusMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed:
                isProcessing || isSuccess ? null : pindaiUlang,
                icon: const Icon(Icons.refresh),
                label: const Text('PINDAI ULANG'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
