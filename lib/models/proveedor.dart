class Proveedor {
  final int? id;
  final int? serverId;
  final String nombre;
  final String? contacto;
  final String? telefono;
  final String? email;
  final String? direccion;
  final String? productos;
  final String estado;

  Proveedor({
    this.id,
    this.serverId,
    required this.nombre,
    this.contacto,
    this.telefono,
    this.email,
    this.direccion,
    this.productos,
    this.estado = 'Activo',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'nombre': nombre,
      'contacto': contacto,
      'telefono': telefono,
      'email': email,
      'direccion': direccion,
      'productos': productos,
      'estado': estado,
    };
  }

  factory Proveedor.fromMap(Map<String, dynamic> map) {
    return Proveedor(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      nombre: map['nombre'] as String,
      contacto: map['contacto'] as String?,
      telefono: map['telefono'] as String?,
      email: map['email'] as String?,
      direccion: map['direccion'] as String?,
      productos: map['productos'] as String?,
      estado: map['estado'] as String? ?? 'Activo',
    );
  }

  Proveedor copyWith({
    int? id,
    int? serverId,
    String? nombre,
    String? contacto,
    String? telefono,
    String? email,
    String? direccion,
    String? productos,
    String? estado,
  }) {
    return Proveedor(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      nombre: nombre ?? this.nombre,
      contacto: contacto ?? this.contacto,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      direccion: direccion ?? this.direccion,
      productos: productos ?? this.productos,
      estado: estado ?? this.estado,
    );
  }

  bool get esActivo => estado == 'Activo';
}
