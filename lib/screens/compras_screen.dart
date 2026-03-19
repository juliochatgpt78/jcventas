import 'package:flutter/material.dart';
import '../models/proveedor.dart';
import '../models/producto.dart';
import '../models/compra.dart';
import '../repositories/proveedor_repository.dart';
import '../repositories/producto_repository.dart';
import '../repositories/compra_repository.dart';
import '../services/api_service.dart';
import '../services/sync_service.dart';
import 'proveedores_screen.dart';
import 'productos_screen.dart';

class ComprasScreen extends StatefulWidget {
  const ComprasScreen({super.key});

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  final ProveedorRepository _proveedorRepo = ProveedorRepository();
  final ProductoRepository _productoRepo = ProductoRepository();
  final CompraRepository _compraRepo = CompraRepository();

  List<Proveedor> _proveedores = [];
  List<Producto> _productos = [];
  List<Compra> _compras = [];
  
  bool _isLoading = true;
  String _filtroEstado = 'Todas';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    
    try {
      debugPrint('🔍 Cargando datos...');
      
      var proveedores = await _proveedorRepo.getAll();
      var productos = await _productoRepo.getAll();
      var compras = await _compraRepo.getAll();
      
      debugPrint('📊 SQLite local - Proveedores: ${proveedores.length}, Productos: ${productos.length}, Compras: ${compras.length}');
      
      if (proveedores.isEmpty) {
        debugPrint('⚠️ No hay proveedores locales, intentando obtener desde API...');
        try {
          final response = await ApiService.get('proveedores.php');
          if (response['success'] == true && response['data'] != null) {
            final proveedoresData = response['data']['proveedores'] as List<dynamic>?;
            if (proveedoresData != null) {
              for (var p in proveedoresData) {
                try {
                  final proveedor = Proveedor(
                    serverId: p['id'] as int,
                    nombre: p['nombre'] as String,
                    contacto: p['contacto'] as String?,
                    telefono: p['telefono'] as String?,
                    email: p['email'] as String?,
                    direccion: p['direccion'] as String?,
                    productos: p['productos'] as String?,
                    estado: p['estado'] as String? ?? 'Activo',
                  );
                  await _proveedorRepo.insertWithServerId(proveedor, proveedor.serverId!);
                } catch (e) {
                  debugPrint('⚠️ Error guardando proveedor: $e');
                }
              }
              proveedores = await _proveedorRepo.getAll();
            }
          }
        } catch (e) {
          debugPrint('❌ Error obteniendo proveedores desde API: $e');
        }
      }
      
      if (productos.isEmpty) {
        debugPrint('⚠️ No hay productos locales, intentando obtener desde API...');
        try {
          final response = await ApiService.get('productos.php');
          if (response['success'] == true && response['data'] != null) {
            final productosData = response['data']['productos'] as List<dynamic>?;
            if (productosData != null) {
              for (var p in productosData) {
                try {
                  final producto = Producto(
                    serverId: p['id'] as int,
                    nombre: p['nombre'] as String,
                    um: p['um'] as String? ?? 'UND',
                    precioCompra: double.tryParse(p['precio_compra'].toString()) ?? 0,
                    precioVenta: double.tryParse(p['precio_venta'].toString()) ?? 0,
                    stock: int.tryParse(p['stock'].toString()) ?? 0,
                    imagen: p['imagen'] as String?,
                  );
                  await _productoRepo.insertWithServerId(producto, producto.serverId!);
                } catch (e) {
                  debugPrint('⚠️ Error guardando producto: $e');
                }
              }
              productos = await _productoRepo.getAll();
            }
          }
        } catch (e) {
          debugPrint('❌ Error obteniendo productos desde API: $e');
        }
      }
      
      setState(() {
        _proveedores = proveedores;
        _productos = productos;
        _compras = compras;
        _isLoading = false;
      });
      
      debugPrint('✅ Datos cargados: ${_proveedores.length} proveedores, ${_productos.length} productos, ${_compras.length} compras');
    } catch (e, stackTrace) {
      debugPrint('❌ Error cargando datos: $e');
      debugPrint('Stack: $stackTrace');
      setState(() => _isLoading = false);
      _mostrarError('Error al cargar datos: $e');
    }
  }

  Future<void> _diagnosticoSync() async {
    setState(() => _isLoading = true);
    
    try {
      final comprasPendientes = await _compraRepo.getPendientesSync();
      
      String mensaje = '';
      List<String> errores = [];
      
      if (comprasPendientes.isEmpty) {
        mensaje = '✅ No hay compras pendientes de sincronización.\n\n';
        mensaje += 'Todas las compras ya tienen server_id asignado.';
      } else {
        mensaje = '📋 Compras pendientes: ${comprasPendientes.length}\n\n';
        
        for (final compra in comprasPendientes) {
          mensaje += '• Compra #${compra.id} - ${compra.codigo}\n';
          mensaje += '  Total: \$${compra.total.toStringAsFixed(2)}\n';
          
          bool compraValida = true;
          
          // Verificar proveedor
          if (compra.proveedorId != null) {
            final proveedor = await _proveedorRepo.getById(compra.proveedorId!);
            if (proveedor == null) {
              mensaje += '  ❌ ERROR: Proveedor no encontrado\n';
              compraValida = false;
              errores.add('Proveedor ID ${compra.proveedorId} no existe');
            } else {
              mensaje += '  Proveedor: ${proveedor.nombre}\n';
              if (proveedor.serverId == null) {
                mensaje += '  ❌ ERROR: Proveedor sin server_id\n';
                compraValida = false;
                errores.add('Proveedor "${proveedor.nombre}" necesita sincronizarse primero');
              } else {
                mensaje += '  ✓ ServerID: ${proveedor.serverId}\n';
              }
            }
          } else {
            mensaje += '  ❌ ERROR: Sin proveedor asignado\n';
            compraValida = false;
            errores.add('Compra ${compra.codigo} no tiene proveedor');
          }
          
          // Verificar detalles
          final detalles = await _compraRepo.getDetalles(compra.id!);
          mensaje += '  Detalles: ${detalles.length}\n';
          
          for (final detalle in detalles) {
            final producto = await _productoRepo.getById(detalle.productoId);
            if (producto == null) {
              mensaje += '    ❌ Producto ID ${detalle.productoId} no encontrado\n';
              compraValida = false;
              errores.add('Producto ID ${detalle.productoId} no existe');
            } else {
              if (producto.serverId == null) {
                mensaje += '    ❌ ${producto.nombre} - sin server_id\n';
                compraValida = false;
                errores.add('Producto "${producto.nombre}" necesita sincronizarse');
              } else {
                mensaje += '    ✓ ${producto.nombre} (ServerID: ${producto.serverId})\n';
              }
            }
          }
          
          if (compraValida) {
            mensaje += '  ✅ Compra lista para sincronizar\n';
          }
          
          mensaje += '\n';
        }
      }
      
      final productos = await _productoRepo.getAll();
      final proveedores = await _proveedorRepo.getAll();
      
      final prodConServerId = productos.where((p) => p.serverId != null).length;
      final provConServerId = proveedores.where((p) => p.serverId != null).length;
      
      mensaje += '\n--- RESUMEN ---\n';
      mensaje += 'Productos: $prodConServerId/${productos.length} con server_id\n';
      mensaje += 'Proveedores: $provConServerId/${proveedores.length} con server_id\n';
      
      if (errores.isNotEmpty) {
        mensaje += '\n--- ERRORES ENCONTRADOS ---\n';
        mensaje += errores.toSet().join('\n'); // Eliminar duplicados
        mensaje += '\n\n--- SOLUCIÓN ---\n';
        mensaje += '1. Ve a Configuración → Sincronización\n';
        mensaje += '2. Presiona "Sincronizar Todo"\n';
        mensaje += '3. Espera a que termine\n';
        mensaje += '4. Vuelve a intentar sincronizar compras\n';
      }
      
      setState(() => _isLoading = false);
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Diagnóstico de Sincronización'),
            content: SingleChildScrollView(
              child: SelectableText(mensaje, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarError('Error en diagnóstico: $e');
    }
  }

  Future<void> _sincronizarCompras() async {
    setState(() => _isLoading = true);
    
    try {
      debugPrint('🔄 Sincronizando compras manualmente...');
      
      // Primero sincronizar productos y proveedores
      debugPrint('  → Sincronizando productos...');
      final prodResult = await SyncService.instance.sincronizarProductos();
      debugPrint('    Productos: $prodResult');
      
      debugPrint('  → Sincronizando proveedores...');
      final provResult = await SyncService.instance.sincronizarProveedores();
      debugPrint('    Proveedores: $provResult');
      
      // Luego sincronizar compras con log detallado
      debugPrint('  → Sincronizando compras...');
      final result = await SyncService.instance.sincronizarCompras();
      
      setState(() => _isLoading = false);
      
      final subidas = result['subidas'] ?? 0;
      final descargadas = result['descargadas'] ?? 0;
      
      // Verificar si hay compras pendientes
      final pendientes = await _compraRepo.getPendientesSync();
      
      String mensaje = 'Sincronizado: $subidas subidas, $descargadas descargadas';
      
      if (subidas == 0 && pendientes.isNotEmpty) {
        mensaje += '\n\n⚠️ Aún hay ${pendientes.length} compra(s) pendiente(s).';
        mensaje += '\nTodas las validaciones pasaron pero el servidor no aceptó las compras.';
        mensaje += '\n\nPosibles causas en el servidor:';
        mensaje += '\n• El endpoint sync/compras.php no inserta en la BD';
        mensaje += '\n• Hay un error SQL silencioso en el servidor';
        mensaje += '\n• Falta la tabla compras o compra_detalles en el servidor';
        mensaje += '\n\nVerifica los logs del servidor Apache/PHP.';
      } else if (subidas > 0) {
        mensaje += '\n\n✅ Éxito! Las compras se sincronizaron correctamente.';
      }
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Resultado de Sincronización'),
            content: SingleChildScrollView(child: Text(mensaje)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      
      await _cargarDatos();
      
    } catch (e, stackTrace) {
      setState(() => _isLoading = false);
      debugPrint('❌ Error sincronizando: $e');
      debugPrint('Stack: $stackTrace');
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Error de Sincronización'),
            content: Text('Error: $e\n\nRevisa los logs de la consola.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  List<Compra> get _comprasFiltradas {
    if (_filtroEstado == 'Todas') return _compras;
    return _compras.where((c) => c.estado == _filtroEstado).toList();
  }

  double get _totalCompras {
    return _comprasFiltradas
        .where((c) => !c.esCancelada)
        .fold<double>(0, (sum, c) => sum + c.total);
  }

  void _mostrarFormularioCompra() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildFormularioCompra(),
    );
  }

  Widget _buildFormularioCompra() {
    Proveedor? proveedorSeleccionado;
    final fechaController = TextEditingController(
      text: DateTime.now().toIso8601String().split('T')[0],
    );
    final notasController = TextEditingController();
    List<Map<String, dynamic>> productosSeleccionados = [];

    return StatefulBuilder(
      builder: (context, setModalState) {
        double calcularTotal() {
          return productosSeleccionados.fold<double>(
            0,
            (sum, p) => sum + ((p['cantidad'] as int) * (p['precio'] as double)),
          );
        }

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nueva Compra',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),

                _buildSectionTitle('Proveedor', Icons.business),
                const SizedBox(height: 8),
                
                if (_proveedores.isEmpty)
                  _buildMensajeVacio(
                    'No hay proveedores registrados',
                    'Debes crear al menos un proveedor antes de hacer una compra.',
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProveedoresScreen()),
                      );
                    },
                    'Ir a Proveedores',
                    Icons.business,
                  )
                else
                  DropdownButtonFormField<Proveedor>(
                    value: proveedorSeleccionado,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Seleccione un proveedor',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.business),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    items: _proveedores.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(p.nombre, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setModalState(() => proveedorSeleccionado = value);
                    },
                  ),
                
                const SizedBox(height: 16),

                _buildSectionTitle('Fecha', Icons.calendar_today),
                const SizedBox(height: 8),
                TextField(
                  controller: fechaController,
                  decoration: InputDecoration(
                    labelText: 'Fecha de compra',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.calendar_today),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  readOnly: true,
                  onTap: () async {
                    final fecha = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (fecha != null) {
                      fechaController.text = fecha.toIso8601String().split('T')[0];
                    }
                  },
                ),

                const SizedBox(height: 24),

                _buildSectionTitle('Productos', Icons.inventory_2),
                const SizedBox(height: 8),
                
                if (_productos.isEmpty)
                  _buildMensajeVacio(
                    'No hay productos registrados',
                    'Debes crear al menos un producto antes de hacer una compra.',
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProductosScreen()),
                      );
                    },
                    'Ir a Productos',
                    Icons.inventory_2,
                  )
                else ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _mostrarDialogAgregarProducto(
                        context,
                        (producto, cantidad, precio) {
                          setModalState(() {
                            productosSeleccionados.add({
                              'producto': producto,
                              'cantidad': cantidad,
                              'precio': precio,
                            });
                          });
                        },
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar Producto'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  if (productosSeleccionados.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: productosSeleccionados.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final p = productosSeleccionados[index];
                          final producto = p['producto'] as Producto;
                          final cantidad = p['cantidad'] as int;
                          final precio = p['precio'] as double;
                          final subtotal = cantidad * precio;
                          
                          return ListTile(
                            dense: true,
                            title: Text(
                              producto.nombre,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            subtitle: Text('$cantidad x \$${precio.toStringAsFixed(2)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '\$${subtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                  onPressed: () {
                                    setModalState(() {
                                      productosSeleccionados.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],

                const SizedBox(height: 24),

                if (productosSeleccionados.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total:',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '\$${calcularTotal().toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                TextField(
                  controller: notasController,
                  decoration: InputDecoration(
                    labelText: 'Notas (opcional)',
                    hintText: 'Información adicional sobre la compra...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.notes),
                  ),
                  maxLines: 2,
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: (_proveedores.isEmpty || _productos.isEmpty)
                        ? null
                        : () async {
                            if (proveedorSeleccionado == null) {
                              _mostrarError('Por favor seleccione un proveedor');
                              return;
                            }
                            if (productosSeleccionados.isEmpty) {
                              _mostrarError('Por favor agregue al menos un producto');
                              return;
                            }

                            final compra = Compra(
                              codigo: 'COMP-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
                              proveedorId: proveedorSeleccionado!.id,
                              fecha: fechaController.text,
                              total: calcularTotal(),
                              estado: 'Recibida',
                              notas: notasController.text.isNotEmpty ? notasController.text : null,
                            );

                            final detalles = productosSeleccionados.map((p) {
                              final prod = p['producto'] as Producto;
                              return CompraDetalle(
                                compraId: 0,
                                productoId: prod.id!,
                                cantidad: p['cantidad'] as int,
                                precio: p['precio'] as double,
                              );
                            }).toList();

                            try {
                              final compraId = await _compraRepo.insert(compra, detalles);
                              await _cargarDatos();

                              Navigator.pop(context);
                              
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Compra registrada exitosamente (ID: $compraId)'),
                                  backgroundColor: Colors.green,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } catch (e) {
                              _mostrarError('Error al guardar la compra: $e');
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Crear Compra',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  Widget _buildMensajeVacio(
    String titulo,
    String mensaje,
    VoidCallback onPressed,
    String buttonText,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.orange[700]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[800],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            mensaje,
            style: TextStyle(
              color: Colors.orange[700],
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(buttonText),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange[100],
                foregroundColor: Colors.orange[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarDialogAgregarProducto(
    BuildContext context,
    Function(Producto, int, double) onAgregar,
  ) {
    Producto? productoSeleccionado;
    final cantidadController = TextEditingController(text: '1');
    final precioController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar Producto'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<Producto>(
              value: productoSeleccionado,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Producto',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _productos.map((p) {
                return DropdownMenuItem(
                  value: p,
                  child: Text(p.nombre, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (value) {
                productoSeleccionado = value;
                if (value != null) {
                  precioController.text = value.precioCompra.toString();
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: cantidadController,
              decoration: InputDecoration(
                labelText: 'Cantidad',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: precioController,
              decoration: InputDecoration(
                labelText: 'Precio Unitario',
                prefixText: '\$',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (productoSeleccionado == null) {
                _mostrarError('Seleccione un producto');
                return;
              }
              final cantidad = int.tryParse(cantidadController.text) ?? 1;
              final precio = double.tryParse(precioController.text) ?? 0;
              
              if (cantidad <= 0) {
                _mostrarError('La cantidad debe ser mayor a 0');
                return;
              }
              if (precio <= 0) {
                _mostrarError('El precio debe ser mayor a 0');
                return;
              }
              
              onAgregar(productoSeleccionado!, cantidad, precio);
              Navigator.pop(context);
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compras'),
        actions: [
          IconButton(
            onPressed: _diagnosticoSync,
            icon: const Icon(Icons.bug_report),
            tooltip: 'Diagnóstico',
          ),
          IconButton(
            onPressed: _sincronizarCompras,
            icon: const Icon(Icons.sync),
            tooltip: 'Sincronizar compras',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargarDatos,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.blue[50],
                      child: SafeArea(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildResumenCard(
                                    'Total Compras',
                                    '\$${_totalCompras.toStringAsFixed(2)}',
                                    Icons.shopping_cart,
                                    Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildResumenCard(
                                    'Compras',
                                    _compras.length.toString(),
                                    Icons.receipt_long,
                                    Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildResumenCard(
                                    'Proveedores',
                                    _proveedores.length.toString(),
                                    Icons.business,
                                    Colors.green,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildResumenCard(
                                    'Productos',
                                    _productos.length.toString(),
                                    Icons.inventory_2,
                                    Colors.purple,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          _buildFiltroChip('Todas', Colors.blue),
                          const SizedBox(width: 8),
                          _buildFiltroChip('Recibida', Colors.green),
                          const SizedBox(width: 8),
                          _buildFiltroChip('Pendiente', Colors.orange),
                          const SizedBox(width: 8),
                          _buildFiltroChip('Cancelada', Colors.red),
                        ],
                      ),
                    ),
                  ),
                  
                  _comprasFiltradas.isEmpty
                      ? SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_bag, size: 64, color: Colors.grey[300]),
                                const SizedBox(height: 16),
                                Text(
                                  'No hay compras registradas',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final compra = _comprasFiltradas[index];
                              return _buildCompraCard(compra);
                            },
                            childCount: _comprasFiltradas.length,
                          ),
                        ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mostrarFormularioCompra,
        icon: const Icon(Icons.add),
        label: const Text('Nueva Compra'),
      ),
    );
  }

  Widget _buildResumenCard(String titulo, String valor, IconData icono, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icono, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    valor,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltroChip(String estado, Color color) {
    final seleccionado = _filtroEstado == estado;
    
    return ChoiceChip(
      label: Text(estado),
      selected: seleccionado,
      onSelected: (selected) {
        setState(() => _filtroEstado = estado);
      },
      selectedColor: color.withValues(alpha: 0.2),
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: seleccionado ? color : Colors.grey[700],
        fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildCompraCard(Compra compra) {
    Color estadoColor;
    IconData estadoIcon;
    
    switch (compra.estado) {
      case 'Recibida':
        estadoColor = Colors.green;
        estadoIcon = Icons.check_circle;
        break;
      case 'Pendiente':
        estadoColor = Colors.orange;
        estadoIcon = Icons.schedule;
        break;
      case 'Cancelada':
        estadoColor = Colors.red;
        estadoIcon = Icons.cancel;
        break;
      default:
        estadoColor = Colors.grey;
        estadoIcon = Icons.receipt;
    }

    final proveedor = _proveedores.firstWhere(
      (p) => p.id == compra.proveedorId,
      orElse: () => Proveedor(nombre: 'Desconocido', estado: 'Activo'),
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: estadoColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(estadoIcon, color: estadoColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        compra.codigo,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        proveedor.nombre,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: estadoColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    compra.estado,
                    style: TextStyle(
                      color: estadoColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  compra.fecha,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(width: 24),
                Icon(Icons.attach_money, size: 16, color: Colors.green[600]),
                const SizedBox(width: 8),
                Text(
                  '\$${compra.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (compra.notas != null && compra.notas!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.notes, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      compra.notas!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}