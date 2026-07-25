import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../data/services/firebase_service.dart';
import '../../domain/models/mensaje.dart';

final firebaseServiceProvider = Provider((ref) => FirebaseService());

// ID de usuario único para ti
final userProvider = StateProvider<String>((ref) => 'Yo_Mismo_${DateTime.now().millisecondsSinceEpoch % 1000}');

// Guardamos el tiempo de inicio para no notificar mensajes viejos
final startTimeProvider = Provider((ref) => DateTime.now().millisecondsSinceEpoch);

final chatMessagesProvider = StreamProvider<List<Mensaje>>((ref) {
  final service = ref.watch(firebaseServiceProvider);
  final currentUser = ref.watch(userProvider);
  final startTime = ref.watch(startTimeProvider);
  final localNotifications = FlutterLocalNotificationsPlugin();

  return service.mensajesRef.onValue.map((event) {
    final Map<dynamic, dynamic>? data = event.snapshot.value as Map<dynamic, dynamic>?;
    if (data == null) return [];
    
    final messages = data.entries.map((entry) {
      return Mensaje.fromJson(entry.value as Map<dynamic, dynamic>);
    }).toList();

    // Ordenar por tiempo (ascendente)
    messages.sort((a, b) {
      final t1 = a.timestamp is int ? a.timestamp : 0;
      final t2 = b.timestamp is int ? b.timestamp : 0;
      return t1.compareTo(t2);
    });

    // --- NOTIFICACIÓN AUTOMÁTICA CUANDO OTRO ESCRIBE ---
    if (messages.isNotEmpty) {
      final ultimo = messages.last;
      final ts = ultimo.timestamp is int ? ultimo.timestamp : 0;

      // Si el mensaje NO es mío y es NUEVO (después de abrir la app)
      if (ultimo.userId != currentUser && ts > startTime) {
        _notificarNuevoMensaje(ultimo, localNotifications);
      }
    }

    return messages;
  });
});

void _notificarNuevoMensaje(Mensaje mensaje, FlutterLocalNotificationsPlugin plugin) {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'high_importance_channel',
    'Mensajes en vivo',
    importance: Importance.max,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );

  plugin.show(
    mensaje.timestamp.hashCode,
    '🐾 Garfield dice:',
    mensaje.text,
    const NotificationDetails(android: androidDetails),
  );
}
