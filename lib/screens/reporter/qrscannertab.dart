import 'package:flutter/cupertino.dart';
import 'package:machcontrol/models/authentication.dart';
import 'package:machcontrol/screens/reporter/qrscannerscreen.dart';

class QRScannerTab extends StatelessWidget {
  final AppUser user;

  const QRScannerTab({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Escanear QR'),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              CupertinoIcons.qrcode_viewfinder,
              size: 100,
              color: CupertinoColors.activeBlue,
            ),
            const SizedBox(height: 32),
            const Text(
              'Escanear Código QR',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Toca el botón para abrir la cámara y escanear el código QR de la máquina que presenta fallas.',
                style: TextStyle(
                  fontSize: 16,
                  color: CupertinoColors.secondaryLabel,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 48),
            CupertinoButton(
              color: CupertinoColors.activeBlue,
              onPressed: () {
                Navigator.push(
                  context,
                  CupertinoPageRoute(
                    builder: (context) => QRScannerScreen(user: user),
                  ),
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    CupertinoIcons.camera_fill,
                    size: 20,
                    color: CupertinoColors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}