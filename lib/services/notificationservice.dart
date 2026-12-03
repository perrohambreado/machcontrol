import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/cupertino.dart';

import '../firebase_options.dart';
import '../widgets/reportdetailmodal.dart';
import 'reportservice.dart';

// Handler de mensajes con la app en segundo plano o cerrada.
// Si el mensaje trae `notification`, Android/iOS ya muestran la notificación
// del sistema; solo mostramos una local cuando el mensaje es de solo datos,
// para no duplicarla.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  print('🔔 Mensaje en segundo plano: ${message.messageId}');

  if (message.notification == null && message.data.isNotEmpty) {
    await _showBackgroundNotification(message);
  }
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
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    message.data['_notificationTitle'] ?? 'Nuevo Reporte',
    message.data['_notificationBody'] ?? 'Se ha creado un nuevo reporte',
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

  /// Navigator de la app, para abrir un reporte al tocar una notificación.
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Reporte tocado antes de que la app estuviera lista para mostrarlo.
  String? _pendingReportId;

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

    // Los permisos ya los pide FirebaseMessaging.requestPermission.
    const DarwinInitializationSettings initializationSettingsDarwin =
    DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // La app se abrió tocando una notificación local mientras estaba cerrada.
    final launchDetails = await _localNotifications.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if ((launchDetails?.didNotificationLaunchApp ?? false) && launchPayload != null) {
      _handleNotificationPayload(launchPayload);
    }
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
    // El handler de background se registra en main.dart.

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

    // En iOS el sistema ya muestra el banner en primer plano
    // (setForegroundNotificationPresentationOptions), así que no lo duplicamos.
    if (Platform.isIOS && message.notification != null) return;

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
      iOS: DarwinNotificationDetails(),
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
      final reportId = data is Map ? data['reportId'] : null;
      if (reportId is String && reportId.isNotEmpty) {
        print('📱 Navegando al reporte: $reportId');
        _openReport(reportId);
      }
    } catch (e) {
      print('❌ Error manejando payload: $e');
    }
  }

  /// Muestra el detalle del reporte. Si la app todavía no tiene pantalla
  /// (se abrió desde la notificación), lo guarda para [openPendingReport].
  Future<void> _openReport(String reportId) async {
    final context = navigatorKey.currentContext;
    if (context == null) {
      _pendingReportId = reportId;
      return;
    }

    try {
      final report = await ReportService().getReportById(reportId);
      final currentContext = navigatorKey.currentContext;
      if (report == null || currentContext == null || !currentContext.mounted) return;

      await showCupertinoModalPopup(
        context: currentContext,
        builder: (context) => ReportDetailModal(report: report),
      );
    } catch (e) {
      // Por ejemplo, si aún no hay sesión iniciada; se reintenta después.
      _pendingReportId = reportId;
      print('❌ No se pudo abrir el reporte $reportId: $e');
    }
  }

  /// Llamar cuando ya hay sesión y pantalla principal (dashboard del técnico).
  void openPendingReport() {
    final reportId = _pendingReportId;
    if (reportId == null) return;
    _pendingReportId = null;
    _openReport(reportId);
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

  /// Pide al backend que avise a los técnicos.
  /// Devuelve `null` si se envió, o un mensaje para mostrar al usuario si no.
  Future<String?> sendNewReportNotification({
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
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        print('❌ Error al enviar notificación: ${response.statusCode}');
        print('Respuesta: ${response.body}');
        return 'No se pudo avisar a los técnicos (error ${response.statusCode}).';
      }

      final result = jsonDecode(response.body);
      final sent = (result['successCount'] as num?)?.toInt() ?? 0;
      final total = (result['totalTokens'] as num?)?.toInt() ?? 0;
      print('✅ Notificación enviada: $sent/$total técnicos');

      if (total == 0) {
        return 'No hay técnicos con notificaciones activas. '
            'Pídeles que abran la app para registrar su dispositivo.';
      }
      if (sent == 0) {
        return 'No se pudo entregar la notificación a ningún técnico.';
      }
      return null;
    } catch (e) {
      print('❌ Error de red al enviar notificación: $e');
      return 'No se pudo avisar a los técnicos (sin conexión con el servidor).';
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