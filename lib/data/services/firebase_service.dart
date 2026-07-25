import 'package:firebase_database/firebase_database.dart';
import '../../domain/models/mensaje.dart';

class FirebaseService {
  final DatabaseReference _ref =
  FirebaseDatabase.instance.ref('chats/general');

  void enviarMensaje(String text, String autor, String userId) {
    // Usamos ServerValue.timestamp para que el servidor de Firebase 
    // defina la hora exacta y el orden sea perfecto.
    final Map<String, dynamic> mensajeMap = {
      'text': text,
      'autor': autor,
      'userId': userId,
      'timestamp': ServerValue.timestamp, 
    };
    
    _ref.push().set(mensajeMap);
  }

  DatabaseReference get mensajesRef => _ref;
}
