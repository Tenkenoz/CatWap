import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/chat_provider.dart';
import '../../domain/models/mensaje.dart';
import '../widgets/chat_bubble.dart';

class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key});

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _enviarMensaje() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final currentUser = ref.read(userProvider);
    final service = ref.read(firebaseServiceProvider);
    
    service.enviarMensaje(text, 'Yo', currentUser); // Enviamos 'Yo' como autor
    
    _controller.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsyncValue = ref.watch(chatMessagesProvider);
    final currentUser = ref.watch(userProvider);

    return Scaffold(
      appBar: AppBar(
        elevation: 2,
        backgroundColor: Colors.orange[700],
        leading: const Padding(
          padding: EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.pets, color: Colors.orange),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CatWap 🐾', 
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            Text('Conectado', 
              style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          color: Colors.orange[50],
          image: const DecorationImage(
            image: NetworkImage('https://www.transparenttextures.com/patterns/cubes.png'),
            opacity: 0.1,
            repeat: ImageRepeat.repeat,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: messagesAsyncValue.when(
                data: (messages) {
                  final sortedMessages = List<Mensaje>.from(messages)
                    ..sort((a, b) {
                      final t1 = a.timestamp is int ? a.timestamp : 0;
                      final t2 = b.timestamp is int ? b.timestamp : 0;
                      return t1.compareTo(t2);
                    });
                  
                  _scrollToBottom();
                  
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: sortedMessages.length,
                    itemBuilder: (context, index) {
                      final message = sortedMessages[index];
                      return ChatBubble(
                        message: message.text,
                        autor: message.autor,
                        isMe: message.userId == currentUser,
                        timestamp: message.timestamp,
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: Colors.orange)),
                error: (err, stack) => Center(child: Text('Error: $err')),
              ),
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    decoration: const InputDecoration(
                      hintText: 'Miau-ensaje...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    onSubmitted: (_) => _enviarMensaje(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.orange[800],
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  onTap: _enviarMensaje,
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Icon(Icons.send, color: Colors.white, size: 24),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
