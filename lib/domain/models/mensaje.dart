class Mensaje {
  final String text;
  final String autor;
  final dynamic timestamp; // Puede ser int (ms) o Map (ServerValue.timestamp)
  final String userId;

  Mensaje({
    required this.text,
    required this.autor,
    required this.timestamp,
    required this.userId,
  });

  factory Mensaje.fromJson(Map<dynamic, dynamic> json) {
    return Mensaje(
      text: json['text'] as String? ?? '',
      autor: json['autor'] as String? ?? '',
      timestamp: json['timestamp'] ?? 0,
      userId: json['userId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'autor': autor,
      'timestamp': timestamp,
      'userId': userId,
    };
  }
}
