class Usuario {
  final String id;
  final String email;
  final String nombre;
  final String? tokenFCM;

  Usuario({
    required this.id,
    required this.email,
    required this.nombre,
    this.tokenFCM,
  });

  factory Usuario.fromJson(Map<dynamic, dynamic> json) {
    return Usuario(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      tokenFCM: json['tokenFCM'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nombre': nombre,
      'tokenFCM': tokenFCM,
    };
  }
}
