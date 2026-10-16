import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import '../../services/qrservice.dart';
import 'createreportscreen.dart';

class QRScannerScreen extends StatefulWidget {
  final AppUser user;

  const QRScannerScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  bool isScanning = true;
  bool flashOn = false;
  bool isProcessing = false; // Add this to prevent multiple scans

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoNavigationBarBackButton(
          onPressed: () => Navigator.pop(context),
        ),
        middle: const Text('Escanear QR'),
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                flex: 4,
                child: QRView(
                  key: qrKey,
                  onQRViewCreated: _onQRViewCreated,
                  overlay: QrScannerOverlayShape(
                    borderColor: CupertinoColors.activeBlue,
                    borderRadius: 10,
                    borderLength: 30,
                    borderWidth: 10,
                    cutOutSize: 250,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        isProcessing
                            ? 'Validando código QR...'
                            : 'Apunta la cámara al código QR de la máquina',
                        style: const TextStyle(fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          CupertinoButton(
                            onPressed: isProcessing ? null : _toggleFlash,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                    flashOn
                                        ? CupertinoIcons.light_max
                                        : CupertinoIcons.light_min
                                ),
                                const SizedBox(width: 8),
                                Text(flashOn ? 'Flash On' : 'Flash Off'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Loading overlay
          if (isProcessing)
            Container(
              color: CupertinoColors.black.withOpacity(0.3),
              child: const Center(
                child: CupertinoActivityIndicator(
                  radius: 20,
                  color: CupertinoColors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _onQRViewCreated(QRViewController controller) {
    setState(() {
      this.controller = controller;
    });

    controller.scannedDataStream.listen((scanData) {
      if (isScanning && !isProcessing && scanData.code != null) {
        _handleQRResult(scanData.code!);
      }
    });
  }

  void _toggleFlash() async {
    if (controller != null) {
      await controller!.toggleFlash();
      setState(() {
        flashOn = !flashOn;
      });
    }
  }

  void _flipCamera() async {
    if (controller != null) {
      await controller!.flipCamera();
    }
  }

  void _handleQRResult(String qrCode) async {
    setState(() {
      isScanning = false;
      isProcessing = true;
    });

    try {
      // Now this is async and returns a Future
      final machineData = await QRService.validateQRCode(qrCode);

      if (mounted) {
        if (machineData != null) {
          Navigator.pushReplacement(
            context,
            CupertinoPageRoute(
              builder: (context) => CreateReportScreen(
                user: widget.user,
                machineData: machineData,
              ),
            ),
          );
        } else {
          _showErrorDialog('Código QR no válido o máquina inactiva');
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Error al validar el código QR');
      }
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('Intentar de nuevo'),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                isScanning = true;
                isProcessing = false;
              });
            },
          ),
          CupertinoDialogAction(
            child: const Text('Cancelar'),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}