class Empleado {
  final int? id;
  final int? serverId;
  final String codigo;
  final String? imagen;
  final String nombre;
  final String? telefono;
  final String? direccion;
  final String? ubicacion;
  final String? cargo;
  final bool activo;

  Empleado({
    this.id,
    this.serverId,
    required this.codigo,
    this.imagen,
    required this.nombre,
    this.telefono,
    this.direccion,
    this.ubicacion,
    this.cargo,
    this.activo = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'codigo': codigo,
      'imagen': imagen,
      'nombre': nombre,
      'telefono': telefono,
      'direccion': direccion,
      'ubicacion': ubicacion,
      'cargo': cargo,
      'activo': activo ? 1 : 0,
    };
  }

  factory Empleado.fromMap(Map<String, dynamic> map) {
    return Empleado(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      codigo: map['codigo'] as String,
      imagen: map['imagen'] as String?,
      nombre: map['nombre'] as String,
      telefono: map['telefono'] as String?,
      direccion: map['direccion'] as String?,
      ubicacion: map['ubicacion'] as String?,
      cargo: map['cargo'] as String?,
      activo: map['activo'] == 1,
    );
  }

  Empleado copyWith({
    int? id,
    int? serverId,
    String? codigo,
    String? imagen,
    String? nombre,
    String? telefono,
    String? direccion,
    String? ubicacion,
    String? cargo,
    bool? activo,
  }) {
    return Empleado(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      codigo: codigo ?? this.codigo,
      imagen: imagen ?? this.imagen,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      ubicacion: ubicacion ?? this.ubicacion,
      cargo: cargo ?? this.cargo,
      activo: activo ?? this.activo,
    );
  }
}
