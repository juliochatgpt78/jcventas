import 'package:flutter/material.dart';
import '../models/proveedor.dart';
import '../repositories/proveedor_repository.dart';
import '../exceptions/duplicado_exception.dart';
import '../services/sync_service.dart';

class ProveedoresScreen extends StatefulWidget {
  const ProveedoresScreen({super.key});

  @override
  State<ProveedoresScreen> createState() => _ProveedoresScreenState();
}

class _ProveedoresScreenState extends State<ProveedoresScreen> {
  // Repositorio
  final ProveedorRepository _repository = ProveedorRepository();

  // Lista de proveedores
  List<Proveedor> _proveedores = [];
  List<Proveedor> _proveedoresFiltrados = [];
  bool _isLoading = false;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarProveedores();
  }

  Future<void> _cargarProveedores({bool sincronizar = true}) async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Opcionalmente sincronizar proveedores del servidor (no bloqueante)
      if (sincronizar) {
        print('🔄 Descargando proveedores desde MariaDB...');
        try {
          await SyncService.instance.sincronizarProveedores();
        } catch (syncError) {
          print('⚠️ Sincronización falló (usando datos locales): $syncError');
          // No mostrar error de sincronización al usuario, continuar con datos locales
        }
      }
      
      // 2. Siempre cargar proveedores desde SQLite (incluso si sincronización falló)
      final proveedores = await _repository.getAll();
      print('🏢 Proveedores cargados desde SQLite: ${proveedores.length}');
      
      setState(() {
        _proveedores = proveedores;
        _aplicarFiltros();
      });
    } catch (e, stack) {
      print('❌ Error cargando proveedores: $e');
      print('Stack: $stack');
      _mostrarError('Error al cargar proveedores: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _aplicarFiltros() {
    var lista = List<Proveedor>.from(_proveedores);

    if (_busqueda.isNotEmpty) {
      lista = lista.where((p) {
        return p.nombre.toLowerCase().contains(_busqueda.toLowerCase()) ||
               (p.contacto?.toLowerCase().contains(_busqueda.toLowerCase()) ?? false) ||
               (p.telefono?.contains(_busqueda) ?? false);
      }).toList();
    }

    setState(() {
      _proveedoresFiltrados = lista;
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  Future<void> _eliminarProveedor(Proveedor proveedor) async {
    try {
      await _repository.delete(proveedor.id!);
      await _cargarProveedores();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Proveedor eliminado'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      _mostrarError('Error al eliminar proveedor: $e');
    }
  }

  Future<void> _cambiarEstado(Proveedor proveedor) async {
    try {
      final nuevoEstado = proveedor.esActivo ? 'Inactivo' : 'Activo';
      final proveedorActualizado = proveedor.copyWith(estado: nuevoEstado);
      await _repository.update(proveedorActualizado);
      await _cargarProveedores();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Proveedor ${nuevoEstado.toLowerCase()}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _mostrarError('Error al cambiar estado: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final proveedoresActivos = _proveedores.where((p) => p.esActivo).length;
    final proveedoresInactivos = _proveedores.where((p) => !p.esActivo).length;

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
                      hintText: 'Buscar proveedor...',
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
                // Estadísticas
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildStatChip(
                        _proveedores.length.toString(),
                        'Total',
                        Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        proveedoresActivos.toString(),
                        'Activos',
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        proveedoresInactivos.toString(),
                        'Inactivos',
                        Colors.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Lista de proveedores
                Expanded(
                  child: _proveedoresFiltrados.isEmpty
                      ? const Center(child: Text('No hay proveedores'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _proveedoresFiltrados.length,
                          itemBuilder: (context, index) {
                            final proveedor = _proveedoresFiltrados[index];
                            return _buildProveedorCard(proveedor);
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormularioAgregar(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Proveedor'),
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

  Widget _buildProveedorCard(Proveedor proveedor) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: proveedor.esActivo ? Colors.blue[100] : Colors.grey[300],
                  child: Icon(
                    Icons.business,
                    color: proveedor.esActivo ? Colors.blue : Colors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        proveedor.nombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        proveedor.productos ?? 'Sin productos especificados',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: proveedor.esActivo ? Colors.green[100] : Colors.red[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    proveedor.estado,
                    style: TextStyle(
                      color: proveedor.esActivo ? Colors.green[700] : Colors.red[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'editar') {
                      _mostrarFormularioEditar(proveedor);
                    } else if (value == 'eliminar') {
                      _mostrarConfirmacionEliminar(proveedor);
                    } else if (value == 'cambiar_estado') {
                      _cambiarEstado(proveedor);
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
                    PopupMenuItem(
                      value: 'cambiar_estado',
                      child: Row(
                        children: [
                          Icon(
                            proveedor.esActivo ? Icons.block : Icons.check_circle,
                            size: 20,
                            color: proveedor.esActivo ? Colors.orange : Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Text(proveedor.esActivo ? 'Desactivar' : 'Activar'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'eliminar',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 20, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Eliminar', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    Icons.person_outline,
                    'Contacto',
                    proveedor.contacto ?? 'Sin contacto',
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    Icons.phone_outlined,
                    'Teléfono',
                    proveedor.telefono ?? 'Sin teléfono',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoItem(
              Icons.email_outlined,
              'Email',
              proveedor.email ?? 'Sin email',
            ),
            const SizedBox(height: 8),
            _buildInfoItem(
              Icons.location_on_outlined,
              'Dirección',
              proveedor.direccion ?? 'Sin dirección',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _mostrarFormularioAgregar() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildFormularioProveedor(),
    );
  }

  void _mostrarFormularioEditar(Proveedor proveedor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildFormularioProveedor(proveedor: proveedor),
    );
  }

  void _mostrarConfirmacionEliminar(Proveedor proveedor) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Proveedor'),
        content: Text('¿Estás seguro de eliminar "${proveedor.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminarProveedor(proveedor);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioProveedor({Proveedor? proveedor}) {
    final esEdicion = proveedor != null;
    final nombreController = TextEditingController(text: esEdicion ? proveedor.nombre : '');
    final contactoController = TextEditingController(text: esEdicion ? proveedor.contacto ?? '' : '');
    final telefonoController = TextEditingController(text: esEdicion ? proveedor.telefono ?? '' : '');
    final emailController = TextEditingController(text: esEdicion ? proveedor.email ?? '' : '');
    final direccionController = TextEditingController(text: esEdicion ? proveedor.direccion ?? '' : '');
    final productosController = TextEditingController(text: esEdicion ? proveedor.productos ?? '' : '');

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
            esEdicion ? 'Editar Proveedor' : 'Nuevo Proveedor',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Nombre de la Empresa',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.business),
            ),
            controller: nombreController,
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Persona de Contacto',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
            controller: contactoController,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Teléfono',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  controller: telefonoController,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  controller: emailController,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Dirección',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on),
            ),
            controller: direccionController,
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Tipo de Productos',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.inventory_2),
            ),
            controller: productosController,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () async {
                      // Prevenir múltiples clicks
                      if (_isLoading) return;
                      
                      setState(() {
                        _isLoading = true;
                      });
                      
                      try {
                        if (esEdicion) {
                          final proveedorActualizado = proveedor.copyWith(
                            nombre: nombreController.text.isNotEmpty ? nombreController.text : proveedor.nombre,
                            contacto: contactoController.text.isNotEmpty ? contactoController.text : null,
                            telefono: telefonoController.text.isNotEmpty ? telefonoController.text : null,
                            email: emailController.text.isNotEmpty ? emailController.text : null,
                            direccion: direccionController.text.isNotEmpty ? direccionController.text : null,
                            productos: productosController.text.isNotEmpty ? productosController.text : null,
                          );
                          await _repository.update(proveedorActualizado);
                        } else {
                          final nuevoProveedor = Proveedor(
                            nombre: nombreController.text.isNotEmpty ? nombreController.text : 'Nuevo Proveedor',
                            contacto: contactoController.text.isNotEmpty ? contactoController.text : null,
                            telefono: telefonoController.text.isNotEmpty ? telefonoController.text : null,
                            email: emailController.text.isNotEmpty ? emailController.text : null,
                            direccion: direccionController.text.isNotEmpty ? direccionController.text : null,
                            productos: productosController.text.isNotEmpty ? productosController.text : null,
                            estado: 'Activo',
                          );
                          await _repository.insert(nuevoProveedor);
                        }
                        Navigator.pop(context);
                        // No sincronizar aquí, ya que el AutoSyncService lo hará
                        await _cargarProveedores(sincronizar: false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(esEdicion ? 'Proveedor actualizado' : 'Proveedor agregado'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } on DuplicadoException catch (e) {
                        _mostrarError(e.message);
                      } catch (e) {
                        _mostrarError('Error al guardar proveedor: $e');
                      } finally {
                        if (mounted) {
                          setState(() {
                            _isLoading = false;
                          });
                        }
                      }
                    },
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(esEdicion ? 'Guardar Cambios' : 'Agregar Proveedor'),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
