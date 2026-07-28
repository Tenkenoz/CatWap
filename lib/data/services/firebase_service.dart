import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../domain/models/usuario.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  static const String _serverKey = 'AIzaSyCjHa6pK80ikScyOMkNP2xB2Da-9I0f-Ms';

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> registrar(String email, String password, String nombre) async {
    final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    if (credential.user != null) {
      await _guardarUsuario(credential.user!, nombre);
    }
    return credential;
  }

  Future<UserCredential> login(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    if (credential.user != null) {
      await actualizarTokenFCM();
    }
    return credential;
  }

  Future<void> logout() => _auth.signOut();

  Future<void> _guardarUsuario(User user, String nombre) async {
    String? token;
    try {
      token = await FirebaseMessaging.instance.getToken();
    } catch (_) {}
    
    final usuario = Usuario(
      id: user.uid,
      email: user.email!,
      nombre: nombre,
      tokenFCM: token,
    );
    await _db.child('usuarios').child(user.uid).set(usuario.toJson());
  }

  Future<void> actualizarTokenFCM() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          await _db.child('usuarios').child(user.uid).update({'tokenFCM': token});
        }
      } catch (_) {}
    }
  }

  void escucharCambiosDeToken() {
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      final user = _auth.currentUser;
      if (user != null) {
        await _db.child('usuarios').child(user.uid).update({'tokenFCM': newToken});
      }
    });
  }

  Stream<Usuario?> getUsuarioStream(String uid) {
    return _db.child('usuarios').child(uid).onValue.map((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        final Map<dynamic, dynamic> map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        return Usuario.fromJson(map);
      }
      return null;
    });
  }

  Stream<List<Usuario>> getUsuarios() {
    return _db.child('usuarios').onValue.map((event) {
      final Map<dynamic, dynamic>? data = event.snapshot.value as Map?;
      if (data == null) return [];
      final currentUser = _auth.currentUser;
      final currentUid = currentUser?.uid;
      final currentEmail = currentUser?.email?.trim().toLowerCase();

      final Map<String, Usuario> usuariosUnicosPorEmail = {};

      for (var e in data.entries) {
        final map = Map<dynamic, dynamic>.from(e.value as Map);
        if (map['id'] == null || (map['id'] as String).isEmpty) {
          map['id'] = e.key;
        }
        final usuario = Usuario.fromJson(map);
        final emailNorm = usuario.email.trim().toLowerCase();

        // Omitir el usuario autenticado (por ID o por correo)
        if ((currentUid != null && usuario.id == currentUid) ||
            (currentEmail != null && emailNorm == currentEmail)) {
          continue;
        }

        if (emailNorm.isNotEmpty) {
          // Si hay duplicados con el mismo correo, conservamos el que tenga nombre definido
          if (!usuariosUnicosPorEmail.containsKey(emailNorm) ||
              (usuariosUnicosPorEmail[emailNorm]!.nombre.isEmpty && usuario.nombre.isNotEmpty)) {
            usuariosUnicosPorEmail[emailNorm] = usuario;
          }
        }
      }

      return usuariosUnicosPorEmail.values.toList();
    });
  }

  Future<Usuario?> getUsuarioById(String uid) async {
    final snapshot = await _db.child('usuarios').child(uid).get();
    if (snapshot.exists && snapshot.value != null) {
      return Usuario.fromJson(Map<dynamic, dynamic>.from(snapshot.value as Map));
    }
    return null;
  }

  String getChatId(String peerId) {
    final currentId = _auth.currentUser?.uid ?? '';
    return currentId.hashCode <= peerId.hashCode
        ? '${currentId}_$peerId'
        : '${peerId}_$currentId';
  }

  DatabaseReference getMensajesRef(String chatId) => _db.child('chats').child(chatId);

  Future<void> enviarMensajePrivado(String peerId, String text) async {
    final senderId = _auth.currentUser?.uid ?? '';
    final chatId = getChatId(peerId);
    final mensaje = {
      'text': text,
      'senderId': senderId,
      'timestamp': ServerValue.timestamp,
    };
    await _db.child('chats').child(chatId).push().set(mensaje);

    // Obtener datos del remitente
    final senderUser = await getUsuarioById(senderId);
    final senderName = senderUser?.nombre.isNotEmpty == true
        ? senderUser!.nombre
        : (_auth.currentUser?.email ?? 'Usuario');

    // 1. Guardar notificacion en Realtime Database para entregas directas en vivo
    await _db.child('notificaciones').child(peerId).push().set({
      'senderId': senderId,
      'senderName': senderName,
      'senderEmail': _auth.currentUser?.email ?? '',
      'text': text,
      'timestamp': ServerValue.timestamp,
    });

    // 2. Enviar push notification via FCM HTTP API
    await _sendPushNotification(peerId, senderName, text);
  }

  Future<void> _sendPushNotification(String peerId, String senderName, String text) async {
    try {
      final peerUser = await getUsuarioById(peerId);
      if (peerUser == null || peerUser.tokenFCM == null || peerUser.tokenFCM!.isEmpty) return;

      final payload = {
        'to': peerUser.tokenFCM,
        'priority': 'high',
        'notification': {
          'title': senderName,
          'body': text,
          'sound': 'default',
        },
        'data': {
          'senderId': _auth.currentUser!.uid,
          'senderEmail': _auth.currentUser!.email ?? '',
          'senderName': senderName,
          'peerId': peerId,
          'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        },
      };

      await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$_serverKey',
        },
        body: jsonEncode(payload),
      );
    } catch (e) {
      // Error silencioso
    }
  }
}

