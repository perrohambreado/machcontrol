import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:machcontrol/screens/machcontrolapp.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';
import 'models/authentication.dart';
import 'screens/authwrapper.dart';
import 'services/notificationservice.dart';

// IMPORTANTE: Esta función debe estar en el nivel superior (no dentro de clase)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Inicializar Firebase si no está inicializado
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('🔔 [BACKGROUND] Mensaje recibido: ${message.messageId}');
  print('📱 [BACKGROUND] Título: ${message.notification?.title}');
  print('📝 [BACKGROUND] Cuerpo: ${message.notification?.body}');
  print('📦 [BACKGROUND] Data: ${message.data}');

  // Mostrar notificación local cuando la app está cerrada
  await _showBackgroundNotification(message);
}

// Función helper para mostrar notificación cuando la app está cerrada
Future<void> _showBackgroundNotification(RemoteMessage message) async {
  // Esta función debe coincidir con la del NotificationService
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
  AndroidNotificationDetails(
    'new_report',
    'New Report',
    channelDescription: 'Notifications for new maintenance reports',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
    playSound: true,
    enableVibration: true,
    enableLights: true,
    showWhen: true,
    when: null,
    largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
  );

  const NotificationDetails platformChannelSpecifics = NotificationDetails(
    android: androidPlatformChannelSpecifics,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  // Inicializar el plugin si no está inicializado
  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    message.notification?.title ?? 'Nuevo Reporte',
    message.notification?.body ?? 'Se ha creado un nuevo reporte',
    platformChannelSpecifics,
    payload: message.data.isNotEmpty ? message.data.toString() : null,
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('🚀 Inicializando aplicación...');

  try {
    // 1. Inicializar Firebase PRIMERO
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase inicializado');

    // 2. Registrar el handler de background ANTES de inicializar el servicio
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    print('✅ Background handler registrado');

    // 3. Inicializar el servicio de notificaciones
    await NotificationService().initialize();
    print('✅ Servicio de notificaciones inicializado');

    // 4. Verificar token inicial
    final token = await FirebaseMessaging.instance.getToken();
    print('📱 Token inicial: ${token?.substring(0, 20) ?? 'NO TOKEN'}...');

  } catch (e) {
    print('❌ Error durante la inicialización: $e');
  }

  runApp(
    ChangeNotifierProvider(
      create: (context) => AuthService(),
      child: const MachControlApp(),
    ),
  );
}
