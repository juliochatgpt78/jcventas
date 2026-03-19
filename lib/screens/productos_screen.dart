import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../repositories/producto_repository.dart';
import '../repositories/unidad_medida_repository.dart';
import '../services/api_service.dart';
import '../services/sync_service.dart';
import 'unidades_medida_screen.dart';

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  // Repositorio para persistencia
  final ProductoRepository _productoRepo = ProductoRepository();

  // Lista de productos desde la base de datos
  List<Producto> _productos = [];
  List<Producto> _productosFiltrados = [];
  bool _isLoading = false;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarProductos();
  }

  Future<void> _cargarProductos() async {
    setState(() => _isLoading = true);

    try {
      print('🔍 Cargando productos...');
      
      // 1. Intentar sincronizar productos del servidor
      print('🔄 Intentando sincronizar productos...');
      try {
        await SyncService.instance.sincronizarProductos();
      } catch (syncError) {
        print('⚠️ Sincronización falló: $syncError');
      }
      
      // 2. Cargar productos desde SQLite
      var productos = await _productoRepo.getAll();
      print('📦 SQLite local - Productos: ${productos.length}');
      
      // 3. Si no hay productos locales, obtener directamente desde API
      if (productos.isEmpty) {
        print('⚠️ No hay productos locales, obteniendo desde API...');
        try {
          final response = await ApiService.get('productos.php');
          print('📥 Respuesta API: $response');
          
          if (response['success'] == true && response['data'] != null) {
            final productosData = response['data']['productos'] as List<dynamic>?;
            if (productosData != null) {
              productos = productosData.map((p) => Producto(
                id: p['id'] as int,
                serverId: p['id'] as int,
                imagen: p['imagen'] as String?,
                nombre: p['nombre'] as String,
                um: p['um'] as String? ?? 'UND',
                precioCompra: double.tryParse(p['precio_compra'].toString()) ?? 0,
                precioVenta: double.tryParse(p['precio_venta'].toString()) ?? 0,
                stock: int.tryParse(p['stock'].toString()) ?? 0,
              )).toList();
              print('✅ Productos cargados desde API: ${productos.length}');
            }
          }
        } catch (e) {
          print('❌ Error obteniendo desde API: $e');
        }
      }
      
      setState(() {
        _productos = productos;
        _aplicarFiltros();
        _isLoading = false;
      });
      
      print('✅ Total productos mostrados: ${_productos.length}');
    } catch (e, stack) {
      print('❌ Error cargando productos: $e');
      print('Stack: $stack');
      setState(() => _isLoading = false);
      _mostrarError('Error al cargar productos: $e');
    }
  }

  void _aplicarFiltros() {
    var lista = List<Producto>.from(_productos);

    if (_busqueda.isNotEmpty) {
      lista = lista.where((p) {
        return p.nombre.toLowerCase().contains(_busqueda.toLowerCase());
      }).toList();
    }

    setState(() {
      _productosFiltrados = lista;
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  Future<void> _eliminarProducto(Producto producto) async {
    try {
      if (producto.id != null) {
        await _productoRepo.delete(producto.id!);
        await _cargarProductos();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Producto eliminado'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      _mostrarError('Error al eliminar producto: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final productosBajoStock = _productos.where((p) => p.stock < 10).length;

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Barra de búsqueda
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Buscar producto...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    onChanged: (value) {
                      setState(() {
                        _busqueda = value;
                      });
                      _aplicarFiltros();
                    },
                  ),
                ),
                // Estadísticas rápidas
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildStatChip('${_productos.length}', 'Productos', Colors.blue),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        productosBajoStock.toString(),
                        'Bajos Stock',
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Lista de productos
                Expanded(
                  child: _productosFiltrados.isEmpty
                      ? const Center(child: Text('No hay productos'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _productosFiltrados.length,
                          itemBuilder: (context, index) {
                            final producto = _productosFiltrados[index];
                            return _buildProductCard(producto);
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Botón de diagnóstico temporal
          FloatingActionButton.small(
            onPressed: () {
              print('🔧 DIAGNÓSTICO Productos:');
              print('   _productos.length: ${_productos.length}');
              print('   _productosFiltrados.length: ${_productosFiltrados.length}');
              print('   _busqueda: "$_busqueda"');
              for (var p in _productos) {
                print('   📦 ID:${p.id} | ServerID:${p.serverId} | ${p.nombre} | Stock:${p.stock}');
              }
              
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Diagnóstico Productos'),
                  content: Text(
                    'Total en _productos: ${_productos.length}\n'
                    'Mostrando (_productosFiltrados): ${_productosFiltrados.length}\n'
                    'Búsqueda actual: "$_busqueda"\n\n'
                    'Productos:\n'
                    '${_productos.map((p) => "• ${p.nombre} (ID:${p.id})").join("\n")}'
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
            backgroundColor: Colors.orange,
            child: const Icon(Icons.bug_report),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            onPressed: () => _mostrarFormularioAgregar(),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Producto'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String value, String label, Color color) {
    return Chip(
      avatar: CircleAvatar(
        backgroundColor: color,
        child: Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      label: Text(label),
      backgroundColor: color.withValues(alpha: 26),
    );
  }

  Widget _buildProductCard(Producto producto) {
    final margen = producto.precioVenta - producto.precioCompra;
    final porcentajeMargen = producto.precioCompra > 0
        ? ((margen / producto.precioCompra) * 100).toStringAsFixed(1)
        : '0.0';
    final stockBajo = producto.stock < 10;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Imagen del producto
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                producto.imagen ?? 'https://via.placeholder.com/60',
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[300],
                    child: const Icon(Icons.image, color: Colors.grey),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            // Información del producto
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          producto.um ?? 'UND',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Margen: $porcentajeMargen%',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Precio de compra
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Precio Compra',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '\$${producto.precioCompra.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Precio de venta
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Precio Venta',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '\$${producto.precioVenta.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Stock
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Stock',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '${producto.stock}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: stockBajo ? Colors.red : Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Menú de opciones
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'editar') {
                  _mostrarFormularioEditar(producto);
                } else if (value == 'eliminar') {
                  _confirmarEliminar(producto);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'editar',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Editar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'eliminar',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Eliminar', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmarEliminar(Producto producto) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Estás seguro de que quieres eliminar "${producto.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminarProducto(producto);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _mostrarFormularioAgregar() {
    _mostrarFormularioProducto(null);
  }

  void _mostrarFormularioEditar(Producto producto) {
    _mostrarFormularioProducto(producto);
  }

  void _mostrarFormularioProducto(Producto? producto) async {
    final esEdicion = producto != null;
    final nombreController = TextEditingController(text: producto?.nombre ?? '');
    final stockController = TextEditingController(text: producto?.stock.toString() ?? '0');
    final precioCompraController = TextEditingController(
        text: producto?.precioCompra.toString() ?? '0.00');
    final precioVentaController = TextEditingController(
        text: producto?.precioVenta.toString() ?? '0.00');

    // Cargar unidades de medida
    final unidadRepo = UnidadMedidaRepository();
    await unidadRepo.inicializarUnidadesPorDefecto();
    final unidades = await unidadRepo.getAll(soloActivas: true);
    
    // Seleccionar unidad actual del producto o UND por defecto
    String umSeleccionada = producto?.um ?? 'UND';
    
    // Si la unidad del producto no está en la lista activa, usar UND
    if (!unidades.any((u) => u.codigo == umSeleccionada)) {
      umSeleccionada = 'UND';
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esEdicion ? 'Editar Producto' : 'Nuevo Producto',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                // Imagen placeholder
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Nombre del Producto',
                    border: OutlineInputBorder(),
                  ),
                  controller: nombreController,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Dropdown de Unidad de Medida
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Unidad de Medida',
                          border: OutlineInputBorder(),
                        ),
                        value: umSeleccionada,
                        items: unidades.map((unidad) {
                          return DropdownMenuItem<String>(
                            value: unidad.codigo,
                            child: Text('${unidad.codigo} - ${unidad.nombre}'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setModalState(() {
                              umSeleccionada = value;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Botón para gestionar unidades
                    IconButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UnidadesMedidaScreen(),
                          ),
                        );
                        // Recargar unidades al volver
                        final nuevasUnidades = await unidadRepo.getAll(soloActivas: true);
                        setModalState(() {
                          unidades.clear();
                          unidades.addAll(nuevasUnidades);
                          // Verificar que la selección actual siga siendo válida
                          if (!unidades.any((u) => u.codigo == umSeleccionada)) {
                            umSeleccionada = 'UND';
                          }
                        });
                      },
                      icon: const Icon(Icons.settings),
                      tooltip: 'Gestionar unidades',
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        decoration: const InputDecoration(
                          labelText: 'Stock',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        controller: stockController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          labelText: 'Precio Compra',
                          border: OutlineInputBorder(),
                          prefixText: '\$',
                        ),
                        keyboardType: TextInputType.number,
                        controller: precioCompraController,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          labelText: 'Precio Venta',
                          border: OutlineInputBorder(),
                          prefixText: '\$',
                        ),
                        keyboardType: TextInputType.number,
                        controller: precioVentaController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        final nombre = nombreController.text.trim();
                        final stock = int.tryParse(stockController.text) ?? 0;
                        final precioCompra = double.tryParse(precioCompraController.text) ?? 0;
                        final precioVenta = double.tryParse(precioVentaController.text) ?? 0;

                        if (nombre.isEmpty) {
                          _mostrarError('El nombre es requerido');
                          return;
                        }

                        if (esEdicion && producto.id != null) {
                          // Actualizar producto existente
                          final productoActualizado = producto.copyWith(
                            nombre: nombre,
                            um: umSeleccionada,
                            stock: stock,
                            precioCompra: precioCompra,
                            precioVenta: precioVenta,
                          );
                          await _productoRepo.update(productoActualizado);
                        } else {
                          // Crear nuevo producto
                          final nuevoProducto = Producto(
                            nombre: nombre,
                            um: umSeleccionada,
                            stock: stock,
                            precioCompra: precioCompra,
                            precioVenta: precioVenta,
                            imagen: 'https://via.placeholder.com/60',
                          );
                          await _productoRepo.insert(nuevoProducto);
                        }

                        Navigator.pop(context);
                        await _cargarProductos();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(esEdicion ? 'Producto actualizado' : 'Producto agregado'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        _mostrarError('Error al guardar producto: $e');
                      }
                    },
                    child: Text(esEdicion ? 'Guardar Cambios' : 'Agregar Producto'),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}
