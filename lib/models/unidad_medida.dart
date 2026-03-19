class UnidadMedida {
  final int? id;
  final String codigo;
  final String nombre;
  final String? descripcion;
  final bool activo;

  UnidadMedida({
    this.id,
    required this.codigo,
    required this.nombre,
    this.descripcion,
    this.activo = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'descripcion': descripcion,
      'activo': activo ? 1 : 0,
    };
  }

  factory UnidadMedida.fromMap(Map<String, dynamic> map) {
    return UnidadMedida(
      id: map['id'] as int?,
      codigo: map['codigo'] as String,
      nombre: map['nombre'] as String,
      descripcion: map['descripcion'] as String?,
      activo: (map['activo'] as int? ?? 1) == 1,
    );
  }

  UnidadMedida copyWith({
    int? id,
    String? codigo,
    String? nombre,
    String? descripcion,
    bool? activo,
  }) {
    return UnidadMedida(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      activo: activo ?? this.activo,
    );
  }

  @override
  String toString() => '$codigo - $nombre';
}
