import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../main.dart';
import '../../presentation/views/chat_view.dart';
import '../../data/services/firebase_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) {
    print("Background message: ${message.messageId}");
  }
}

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseService _firebaseService = FirebaseService();
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  Future<void> initialize() async {
    // Solicitud de permisos para Android 13+ y iOS
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        _handleNotificationTapFromDetails(details);
      },
    );

    const androidChannel = AndroidNotificationChannel(
      'chat_channel',
      'Chat Notifications',
      description: 'Notificaciones de mensajes de CatWap',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    
    await _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // 1. Manejo de notificaciones FCM en primer plano
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      final senderId = message.data['senderId'];
      if (notification != null) {
        _mostrarNotificacionLocal(
          id: message.hashCode,
          title: notification.title ?? 'Nuevo mensaje',
          body: notification.body ?? '',
          payload: senderId,
        );
      }
    });

    // 2. Manejo de toque cuando la app esta en segundo plano
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNotificationClick(message);
    });

    // 3. Manejo de toque cuando la app estaba completamente cerrada
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      await Future.delayed(const Duration(seconds: 1));
      _handleNotificationClick(initialMessage);
    }

    // 4. Iniciar listener de notificaciones en tiempo real desde Realtime Database
    _escucharNotificacionesDatabase();
  }

  void _escucharNotificacionesDatabase() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        final notifRef = _db.child('notificaciones').child(user.uid);
        // Escuchar nuevos mensajes recibidos
        notifRef.limitToLast(1).onChildAdded.listen((event) {
          if (event.snapshot.exists && event.snapshot.value != null) {
            final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            final senderId = data['senderId'] as String?;
            final senderName = data['senderName'] as String? ?? 'Nuevo Mensaje';
            final text = data['text'] as String? ?? '';

            // Solo mostrar si el mensaje no es propio
            if (senderId != null && senderId != user.uid) {
              _mostrarNotificacionLocal(
                id: event.snapshot.key.hashCode,
                title: senderName,
                body: text,
                payload: senderId,
              );
            }
          }
        });
      }
    });
  }

  void _mostrarNotificacionLocal({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) {
    _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'chat_channel',
          'Chat Notifications',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: payload,
    );
  }

  void _handleNotificationTapFromDetails(NotificationResponse details) {
    final senderId = details.payload;
    if (senderId != null && senderId.isNotEmpty) {
      _navigateToChat(senderId);
    }
  }

  void _handleNotificationClick(RemoteMessage message) {
    final senderId = message.data['senderId'];
    if (senderId != null && senderId.isNotEmpty) {
      _navigateToChat(senderId);
    }
  }

  Future<void> _navigateToChat(String senderId) async {
    try {
      final senderUser = await _firebaseService.getUsuarioById(senderId);
      if (senderUser != null && navigatorKey.currentContext != null) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (context) => ChatView(peer: senderUser),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error navigating to chat: $e");
      }
    }
  }
}

