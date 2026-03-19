class Producto {
  final int? id;
  final int? serverId;
  final String? imagen;
  final String nombre;
  final String um;
  final double precioCompra;
  final double precioVenta;
  final int stock;

  Producto({
    this.id,
    this.serverId,
    this.imagen,
    required this.nombre,
    this.um = 'UND',
    this.precioCompra = 0,
    this.precioVenta = 0,
    this.stock = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'imagen': imagen,
      'nombre': nombre,
      'um': um,
      'precio_compra': precioCompra,
      'precio_venta': precioVenta,
      'stock': stock,
    };
  }

  factory Producto.fromMap(Map<String, dynamic> map) {
    return Producto(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      imagen: map['imagen'] as String?,
      nombre: map['nombre'] as String,
      um: map['um'] as String? ?? 'UND',
      precioCompra: (map['precio_compra'] as num?)?.toDouble() ?? 0,
      precioVenta: (map['precio_venta'] as num?)?.toDouble() ?? 0,
      stock: map['stock'] as int? ?? 0,
    );
  }

  Producto copyWith({
    int? id,
    int? serverId,
    String? imagen,
    String? nombre,
    String? um,
    double? precioCompra,
    double? precioVenta,
    int? stock,
  }) {
    return Producto(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      imagen: imagen ?? this.imagen,
      nombre: nombre ?? this.nombre,
      um: um ?? this.um,
      precioCompra: precioCompra ?? this.precioCompra,
      precioVenta: precioVenta ?? this.precioVenta,
      stock: stock ?? this.stock,
    );
  }

  double get margen => precioVenta - precioCompra;

  double get porcentajeMargen => precioCompra > 0 ? ((margen / precioCompra) * 100) : 0;
}
