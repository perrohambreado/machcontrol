import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:machcontrol/screens/machcontrolapp.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/authentication.dart';
import 'services/notificationservice.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('🚀 Inicializando aplicación...');

  try {
    // 1. Inicializar Firebase PRIMERO
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase inicializado');

    // 2. Registrar el handler de background ANTES de inicializar el servicio
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    debugPrint('✅ Background handler registrado');

    // 3. Inicializar el servicio de notificaciones
    await NotificationService().initialize();
    debugPrint('✅ Servicio de notificaciones inicializado');

    // 4. Verificar token inicial
    final token = await FirebaseMessaging.instance.getToken();
    debugPrint('📱 Token inicial: ${token?.substring(0, 20) ?? 'NO TOKEN'}...');

  } catch (e) {
    debugPrint('❌ Error durante la inicialización: $e');
  }

  runApp(
    ChangeNotifierProvider(
      create: (context) => AuthService(),
      child: const MachControlApp(),
    ),
  );
}
