class Mensaje {
  final String text;
  final String senderId;
  final dynamic timestamp;

  Mensaje({
    required this.text,
    required this.senderId,
    required this.timestamp,
  });

  factory Mensaje.fromJson(Map<dynamic, dynamic> json) {
    return Mensaje(
      text: json['text'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      timestamp: json['timestamp'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'senderId': senderId,
      'timestamp': timestamp,
    };
  }
}
