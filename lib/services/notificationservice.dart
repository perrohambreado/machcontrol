import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔔 Mensaje en segundo plano: ${message.messageId}');
  print('📱 Título: ${message.notification?.title}');
  print('📝 Cuerpo: ${message.notification?.body}');

  await _showBackgroundNotification(message);
}

Future<void> _showBackgroundNotification(RemoteMessage message) async {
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
  );

  const NotificationDetails platformChannelSpecifics = NotificationDetails(
    android: androidPlatformChannelSpecifics,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    message.notification?.title ?? 'Nuevo Reporte',
    message.notification?.body ?? 'Se ha creado un nuevo reporte',
    platformChannelSpecifics,
    payload: jsonEncode(message.data),
  );
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _channelId = 'new_report';
  static const String _channelName = 'New Report';
  static const String _channelDescription = 'Notifications for new maintenance reports';

  Future<void> initialize() async {
    await _requestPermissions();
    await _initializeLocalNotifications();
    await _createNewReportChannel();
    await _configureFCM();
  }

  Future<void> _requestPermissions() async {
    // Android 13+ notification permission
    if (Platform.isAndroid) {
      final status = await Permission.notification.request();
    }

    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    await _firebaseMessaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  Future<void> _createNewReportChannel() async {
    final androidImplementation = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      try {
        const AndroidNotificationChannel newReportChannel = AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          ledColor: Color.fromARGB(255, 0, 150, 255),
          showBadge: true,
        );

        await androidImplementation.createNotificationChannel(newReportChannel);

        await _verifyChannelCreation();

      } catch (e) {
        print('$e');
      }
    }
  }

  Future<void> _verifyChannelCreation() async {
    final androidImplementation = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      final channels = await androidImplementation.getNotificationChannels();

      if (channels != null) {
        AndroidNotificationChannel? newReportChannel;

        try {
          newReportChannel = channels.firstWhere(
                (channel) => channel.id == _channelId,
          );
        } catch (e) {
          newReportChannel = null;
        }

        if (newReportChannel != null) {
          print('✅ Canal verificado: ${newReportChannel.id} - ${newReportChannel.name}');
        } else {
          print('❌ Canal no encontrado después de crearlo');
        }
      }
    }
  }

  Future<void> _configureFCM() async {
    // IMPORTANTE: Registrar el handler GLOBAL para background
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification taps when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Handle notification tap when app is terminated
    RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      print('📱 Mensaje inicial (app terminated): ${initialMessage.messageId}');
      _handleNotificationTap(initialMessage);
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('🔔 Mensaje en primer plano: ${message.messageId}');
    print('📱 Título: ${message.notification?.title}');
    print('📝 Cuerpo: ${message.notification?.body}');

    await _showLocalNotification(
      title: message.notification?.title ?? 'Nuevo Reporte',
      body: message.notification?.body ?? 'Se ha creado un nuevo reporte',
      payload: jsonEncode(message.data),
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
    AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      enableLights: true,
      autoCancel: true,
      fullScreenIntent: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );
  }

  void _onNotificationTapped(NotificationResponse notificationResponse) {
    final payload = notificationResponse.payload;
    print('🔔 Notificación tocada: $payload');
    if (payload != null) {
      _handleNotificationPayload(payload);
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    print('🔔 Notificación FCM tocada: ${message.data}');
    final payload = jsonEncode(message.data);
    _handleNotificationPayload(payload);
  }

  void _handleNotificationPayload(String payload) {
    try {
      final data = jsonDecode(payload);
      final reportId = data['reportId'];
      print('📱 Navegando al reporte: $reportId');
      // Aquí implementarías la navegación
    } catch (e) {
      print('❌ Error manejando payload: $e');
    }
  }

  Future<void> subscribeTechnicianToNotifications(String technicianId) async {
    try {
      final token = await _firebaseMessaging.getToken();
      if (token != null) {
        print('📱 Token obtenido: ${token.substring(0, 20)}...');

        // Guardar token en el documento del usuario
        await _firestore.collection('users').doc(technicianId).update({
          'deviceToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
          'platform': Platform.operatingSystem,
        });

        await _firebaseMessaging.subscribeToTopic('new_reports');

        print('✅ Técnico suscrito con token guardado en users/$technicianId');

      } else {
        throw Exception('No se pudo obtener el token FCM');
      }
    } catch (e) {
      print('❌ Error suscribiendo a notificaciones: $e');
      rethrow;
    }
  }

  Future<void> unsubscribeTechnicianFromNotifications(String technicianId) async {
    try {
      await _firestore.collection('users').doc(technicianId).update({
        'deviceToken': FieldValue.delete(),
      });

      await _firebaseMessaging.unsubscribeFromTopic('new_reports');

      print('✅ Técnico desuscrito de notificaciones');
    } catch (e) {
      print('❌ Error desuscribiendo de notificaciones: $e');
      rethrow;
    }
  }

  Future<void> sendNewReportNotification({
    required String title,
    required String body,
    required String reportId,
    required String reportType,
    required String machine,
    required bool isMachineStopped,
  }) async {
    final url = Uri.parse('https://us-central1-machcontrol-31d1e.cloudfunctions.net/api/send-report-notification');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'body': body,
          'reportId': reportId,
          'reportType': reportType,
          'machine': machine,
          'isMachineStopped': isMachineStopped.toString(),
        }),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print('✅ Notificación enviada: ${result['successCount']}/${result['totalTokens']} técnicos');
      } else {
        print('❌ Error al enviar notificación: ${response.statusCode}');
        print('Respuesta: ${response.body}');
      }
    } catch (e) {
      print('❌ Error de red al enviar notificación: $e');
    }
  }

  Future<String?> getToken() async {
    return await _firebaseMessaging.getToken();
  }

  void listenForTokenRefresh(String technicianId) {
    _firebaseMessaging.onTokenRefresh.listen((String token) {
      print('🔄 Token actualizado: ${token.substring(0, 20)}...');
      _firestore.collection('users').doc(technicianId).update({
        'deviceToken': token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
        'platform': Platform.operatingSystem,
      });
    });
  }

  Future<void> checkNotificationStatus(String technicianId) async {
    try {
      print('🔍 === VERIFICANDO ESTADO DE NOTIFICACIONES ===');

      final token = await getToken();
      print('📱 Token actual: ${token?.substring(0, 20)}...');

      final userDoc = await _firestore.collection('users').doc(technicianId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        final savedToken = data?['deviceToken'];
        print('💾 Token guardado: ${savedToken?.substring(0, 20) ?? 'No guardado'}...');
        print('🔄 Tokens coinciden: ${token == savedToken}');
      }

      // Verificar permisos
      final notificationStatus = await Permission.notification.status;
      print('📱 Permiso notificaciones: $notificationStatus');

      await debugNewReportChannel();

      print('🔍 === FIN VERIFICACIÓN ===');
    } catch (e) {
      print('❌ Error verificando estado: $e');
    }
  }

  Future<void> debugNewReportChannel() async {
    print('🔍 === DEBUG CANAL NEW_REPORT ===');

    final androidImplementation = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      final channels = await androidImplementation.getNotificationChannels();

      if (channels != null) {
        print('📺 Total de canales: ${channels.length}');

        AndroidNotificationChannel? newReportChannel;

        try {
          newReportChannel = channels.firstWhere(
                (channel) => channel.id == _channelId,
          );
        } catch (e) {
          newReportChannel = null;
        }

        if (newReportChannel != null) {
          print('✅ Canal encontrado:');
          print('   ID: ${newReportChannel.id}');
          print('   Nombre: ${newReportChannel.name}');
          print('   Importancia: ${newReportChannel.importance}');
        } else {
          print('❌ Canal "new_report" NO encontrado');
        }
      }
    }
  }
}