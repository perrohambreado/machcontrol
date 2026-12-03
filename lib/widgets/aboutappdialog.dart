import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Correo de contacto que aparece en "Acerca de".
const String kContactEmail = 'reginarmsj@gmail.com';

/// Muestra el diálogo "Acerca de". La versión se lee del propio APK
/// (campo `version` de pubspec.yaml), así que no hay que tocarla aquí.
Future<void> showAboutAppDialog(BuildContext context) {
  return showCupertinoDialog(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: const Text('Acerca de'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          const Text('Sistema de Reportes de Mantenimiento'),
          const SizedBox(height: 4),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final info = snapshot.data;
              final version = info == null ? '…' : info.version;
              return Text(
                'Versión $version',
                style: const TextStyle(color: CupertinoColors.secondaryLabel),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text('Contacto'),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 4),
            minimumSize: const Size(44, 32),
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: kContactEmail));
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!context.mounted) return;
              showCupertinoDialog(
                context: context,
                builder: (ctx) => CupertinoAlertDialog(
                  title: const Text('Correo copiado'),
                  content: const Text(kContactEmail),
                  actions: [
                    CupertinoDialogAction(
                      child: const Text('OK'),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              );
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.mail, size: 16),
                SizedBox(width: 6),
                Flexible(
                  child: Text(kContactEmail, style: TextStyle(fontSize: 15)),
                ),
              ],
            ),
          ),
          const Text(
            'Toca el correo para copiarlo',
            style: TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel),
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          child: const Text('OK'),
          onPressed: () => Navigator.pop(dialogContext),
        ),
      ],
    ),
  );
}
