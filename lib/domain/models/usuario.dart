class Usuario {
  final String id;
  final String email;
  final String? tokenFCM;

  Usuario({
    required this.id,
    required this.email,
    this.tokenFCM,
  });

  factory Usuario.fromJson(Map<dynamic, dynamic> json) {
    return Usuario(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      tokenFCM: json['tokenFCM'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'tokenFCM': tokenFCM,
    };
  }
}
