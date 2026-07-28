import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/firebase_service.dart';
import '../../domain/models/mensaje.dart';
import '../../domain/models/usuario.dart';

final firebaseServiceProvider = Provider((ref) => FirebaseService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseServiceProvider).authStateChanges;
});

final usuariosProvider = StreamProvider<List<Usuario>>((ref) {
  return ref.watch(firebaseServiceProvider).getUsuarios();
});

final currentUserProvider = StreamProvider<Usuario?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(firebaseServiceProvider).getUsuarioStream(authUser.uid);
});


final chatMessagesProvider = StreamProvider.family<List<Mensaje>, String>((ref, peerId) {
  final service = ref.watch(firebaseServiceProvider);
  final chatId = service.getChatId(peerId);
  return service.getMensajesRef(chatId).onValue.map((event) {
    final Map<dynamic, dynamic>? data = event.snapshot.value as Map?;
    if (data == null) return <Mensaje>[];
    final list = data.entries.map((e) => Mensaje.fromJson(e.value)).toList();
    list.sort((a, b) {
      final aTs = a.timestamp is int ? a.timestamp as int : 0;
      final bTs = b.timestamp is int ? b.timestamp as int : 0;
      return aTs.compareTo(bTs);
    });
    return list;
  });
});
