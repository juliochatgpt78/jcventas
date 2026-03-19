class Cliente {
  final int? id;
  final int? serverId;
  final String? uuid; // Nuevo campo UUID
  final String nombre;
  final String? telefono;
  final String? email;
  final String? direccion;
  final String? documento;
  final String? tipoDocumento;
  final String estado;

  Cliente({
    this.id,
    this.serverId,
    this.uuid, // Añadir al constructor
    required this.nombre,
    this.telefono,
    this.email,
    this.direccion,
    this.documento,
    this.tipoDocumento,
    this.estado = 'Activo',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'uuid': uuid, // Añadir a toMap
      'nombre': nombre,
      'telefono': telefono,
      'email': email,
      'direccion': direccion,
      'documento': documento,
      'tipo_documento': tipoDocumento,
      'estado': estado,
    };
  }

  factory Cliente.fromMap(Map<String, dynamic> map) {
    return Cliente(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      uuid: map['uuid'] as String?, // Añadir a fromMap
      nombre: map['nombre'] as String,
      telefono: map['telefono'] as String?,
      email: map['email'] as String?,
      direccion: map['direccion'] as String?,
      documento: map['documento'] as String?,
      tipoDocumento: map['tipo_documento'] as String?,
      estado: map['estado'] as String? ?? 'Activo',
    );
  }

  Cliente copyWith({
    int? id,
    int? serverId,
    String? uuid, // Añadir a copyWith
    String? nombre,
    String? telefono,
    String? email,
    String? direccion,
    String? documento,
    String? tipoDocumento,
    String? estado,
  }) {
    return Cliente(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      uuid: uuid ?? this.uuid,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      direccion: direccion ?? this.direccion,
      documento: documento ?? this.documento,
      tipoDocumento: tipoDocumento ?? this.tipoDocumento,
      estado: estado ?? this.estado,
    );
  }

  bool get esActivo => estado == 'Activo';
}
