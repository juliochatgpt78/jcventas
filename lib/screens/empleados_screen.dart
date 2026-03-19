import 'package:flutter/material.dart';
import '../models/empleado.dart';
import '../repositories/empleado_repository.dart';
import '../exceptions/duplicado_exception.dart';
import '../services/sync_service.dart';

class EmpleadosScreen extends StatefulWidget {
  const EmpleadosScreen({super.key});

  @override
  State<EmpleadosScreen> createState() => _EmpleadosScreenState();
}

class _EmpleadosScreenState extends State<EmpleadosScreen> {
  // Repositorio
  final EmpleadoRepository _repository = EmpleadoRepository();

  // Lista de empleados
  List<Empleado> _empleados = [];
  List<Empleado> _empleadosFiltrados = [];
  bool _isLoading = false;

  // Ubicaciones disponibles
  final List<String> ubicaciones = [
    'Sucursal Norte',
    'Sucursal Centro',
    'Sucursal Sur',
    'Oficina Principal',
    'Almacén',
  ];

  // Cargos disponibles
  final List<String> cargos = [
    'Vendedor',
    'Cajero',
    'Administrador',
    'Supervisor',
    'Almacenista',
    'Gerente',
  ];

  String _busqueda = '';
  String? _filtroUbicacion;

  @override
  void initState() {
    super.initState();
    _cargarEmpleados();
  }

  Future<void> _cargarEmpleados() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Intentar sincronizar empleados del servidor (no bloqueante)
      print('🔄 Descargando empleados desde MariaDB...');
      try {
        await SyncService.instance.sincronizarEmpleados();
      } catch (syncError) {
        print('⚠️ Sincronización falló (usando datos locales): $syncError');
        // No mostrar error de sincronización al usuario, continuar con datos locales
      }
      
      // 2. Siempre cargar empleados desde SQLite (incluso si sincronización falló)
      final empleados = await _repository.getAll();
      print('📋 Empleados cargados desde SQLite: ${empleados.length}');
      
      setState(() {
        _empleados = empleados;
        _aplicarFiltros();
      });
    } catch (e, stack) {
      print('❌ Error cargando empleados: $e');
      print('Stack: $stack');
      _mostrarError('Error al cargar empleados: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _aplicarFiltros() {
    var lista = List<Empleado>.from(_empleados);

    if (_busqueda.isNotEmpty) {
      lista = lista.where((e) {
        return e.nombre.toLowerCase().contains(_busqueda.toLowerCase()) ||
               e.codigo.toLowerCase().contains(_busqueda.toLowerCase()) ||
               (e.telefono?.contains(_busqueda) ?? false);
      }).toList();
    }

    if (_filtroUbicacion != null && _filtroUbicacion != 'Todas') {
      lista = lista.where((e) => e.ubicacion == _filtroUbicacion).toList();
    }

    setState(() {
      _empleadosFiltrados = lista;
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  Future<void> _eliminarEmpleado(Empleado empleado) async {
    try {
      await _repository.delete(empleado.id!);
      await _cargarEmpleados();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Empleado eliminado'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      _mostrarError('Error al eliminar empleado: $e');
    }
  }

  Future<void> _cambiarEstado(Empleado empleado) async {
    try {
      final nuevoEstado = !empleado.activo;
      final empleadoActualizado = empleado.copyWith(activo: nuevoEstado);
      await _repository.update(empleadoActualizado);
      await _cargarEmpleados();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Empleado ${nuevoEstado ? 'activado' : 'desactivado'}'),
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
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Resumen superior
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.indigo[50],
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildResumenCard(
                          'Total',
                          _empleados.length.toString(),
                          Icons.people,
                          Colors.indigo,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildResumenCard(
                          'Activos',
                          _empleados.where((e) => e.activo).length.toString(),
                          Icons.check_circle,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildResumenCard(
                          'Inactivos',
                          _empleados.where((e) => !e.activo).length.toString(),
                          Icons.person_off,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                // Barra de búsqueda y filtros
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre, teléfono o ID...',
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
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFiltroUbicacionChip(null, 'Todas'),
                            ...ubicaciones.map((u) => _buildFiltroUbicacionChip(u, u)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Lista de empleados
                Expanded(
                  child: _empleadosFiltrados.isEmpty
                      ? const Center(child: Text('No hay empleados'))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _empleadosFiltrados.length,
                          itemBuilder: (context, index) {
                            final empleado = _empleadosFiltrados[index];
                            return _buildEmpleadoCard(empleado);
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormularioEmpleado(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Empleado'),
      ),
    );
  }

  Widget _buildResumenCard(String titulo, String valor, IconData icono, Color color) {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icono, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Column(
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
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltroUbicacionChip(String? ubicacion, String label) {
    final seleccionado = _filtroUbicacion == ubicacion;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: seleccionado,
        onSelected: (selected) {
          setState(() {
            _filtroUbicacion = selected ? ubicacion : null;
          });
          _aplicarFiltros();
        },
        selectedColor: Colors.indigo[100],
        labelStyle: TextStyle(
          color: seleccionado ? Colors.indigo[700] : Colors.grey[700],
          fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildEmpleadoCard(Empleado empleado) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _mostrarDetalleEmpleado(empleado),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Imagen del empleado
              ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Image.network(
                  empleado.imagen ?? 'https://via.placeholder.com/80',
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.person, color: Colors.grey[600], size: 40),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              // Información del empleado
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            empleado.nombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: empleado.activo ? Colors.green[100] : Colors.grey[300],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            empleado.activo ? 'Activo' : 'Inactivo',
                            style: TextStyle(
                              fontSize: 11,
                              color: empleado.activo ? Colors.green[700] : Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${empleado.cargo ?? 'Sin cargo'} • ${empleado.codigo}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Teléfono
                    Row(
                      children: [
                        Icon(Icons.phone, size: 14, color: Colors.blue[600]),
                        const SizedBox(width: 6),
                        Text(
                          empleado.telefono ?? 'Sin teléfono',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Dirección
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 14, color: Colors.red[600]),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            empleado.direccion ?? 'Sin dirección',
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Ubicación
                    Row(
                      children: [
                        Icon(Icons.business, size: 14, color: Colors.purple[600]),
                        const SizedBox(width: 6),
                        Text(
                          empleado.ubicacion ?? 'Sin ubicación',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.purple[700],
                            fontWeight: FontWeight.w500,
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
                    _mostrarFormularioEmpleado(empleado: empleado);
                  } else if (value == 'eliminar') {
                    _mostrarConfirmacionEliminar(empleado);
                  } else if (value == 'cambiar_estado') {
                    _cambiarEstado(empleado);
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
                          empleado.activo ? Icons.person_off : Icons.check_circle,
                          size: 20,
                          color: Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          empleado.activo ? 'Desactivar' : 'Activar',
                          style: const TextStyle(color: Colors.red),
                        ),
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
        ),
      ),
    );
  }

  void _mostrarDetalleEmpleado(Empleado empleado) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Header con imagen
                Center(
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(60),
                        child: Image.network(
                          empleado.imagen ?? 'https://via.placeholder.com/120',
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.person, color: Colors.grey[600], size: 60),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        empleado.nombre,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: empleado.activo ? Colors.green[100] : Colors.grey[300],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          empleado.activo ? 'Activo' : 'Inactivo',
                          style: TextStyle(
                            color: empleado.activo ? Colors.green[700] : Colors.grey[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Información detallada
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      _buildInfoCard('ID Empleado', empleado.codigo, Icons.badge),
                      _buildInfoCard('Cargo', empleado.cargo ?? 'Sin cargo', Icons.work),
                      _buildInfoCard('Teléfono', empleado.telefono ?? 'Sin teléfono', Icons.phone, clickable: true),
                      _buildInfoCard('Dirección', empleado.direccion ?? 'Sin dirección', Icons.location_on),
                      _buildInfoCard('Ubicación / Sucursal', empleado.ubicacion ?? 'Sin ubicación', Icons.business),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Botones de acción
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _mostrarFormularioEmpleado(empleado: empleado);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Editar'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Cerrar'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon, {bool clickable = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.grey[50],
      child: ListTile(
        leading: Icon(icon, color: Colors.indigo),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        trailing: clickable ? Icon(Icons.call, color: Colors.green[600]) : null,
        onTap: clickable ? () {} : null,
      ),
    );
  }

  void _mostrarFormularioEmpleado({Empleado? empleado}) async {
    final esEdicion = empleado != null;
    final nombreController = TextEditingController(text: esEdicion ? empleado.nombre : '');
    final telefonoController = TextEditingController(text: esEdicion ? empleado.telefono ?? '' : '');
    final direccionController = TextEditingController(text: esEdicion ? empleado.direccion ?? '' : '');
    String? ubicacionSeleccionada = esEdicion ? empleado.ubicacion : null;
    String? cargoSeleccionado = esEdicion ? empleado.cargo : null;
    bool activo = esEdicion ? empleado.activo : true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return SingleChildScrollView(
            child: Padding(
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
                    esEdicion ? 'Editar Empleado' : 'Nuevo Empleado',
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
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Subir Foto'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre Completo',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telefonoController,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: direccionController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: cargoSeleccionado,
                          decoration: const InputDecoration(
                            labelText: 'Cargo',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.work),
                          ),
                          items: cargos.map((cargo) {
                            return DropdownMenuItem(
                              value: cargo,
                              child: Text(cargo),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              cargoSeleccionado = value;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: ubicacionSeleccionada,
                          decoration: const InputDecoration(
                            labelText: 'Ubicación',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.business),
                          ),
                          items: ubicaciones.map((ubicacion) {
                            return DropdownMenuItem(
                              value: ubicacion,
                              child: Text(ubicacion),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              ubicacionSeleccionada = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  if (esEdicion) ...[
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Empleado Activo'),
                      subtitle: Text(activo ? 'Puede acceder al sistema' : 'No tiene acceso'),
                      value: activo,
                      onChanged: (value) {
                        setModalState(() {
                          activo = value;
                        });
                      },
                      activeColor: Colors.green,
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          if (esEdicion) {
                            final empleadoActualizado = empleado.copyWith(
                              nombre: nombreController.text.isNotEmpty ? nombreController.text : empleado.nombre,
                              telefono: telefonoController.text.isNotEmpty ? telefonoController.text : empleado.telefono,
                              direccion: direccionController.text.isNotEmpty ? direccionController.text : empleado.direccion,
                              ubicacion: ubicacionSeleccionada ?? empleado.ubicacion,
                              cargo: cargoSeleccionado ?? empleado.cargo,
                              activo: activo,
                            );
                            await _repository.update(empleadoActualizado);
                          } else {
                            final nuevoEmpleado = Empleado(
                              codigo: 'EMP-${(DateTime.now().millisecondsSinceEpoch % 1000).toString().padLeft(3, '0')}',
                              imagen: 'https://via.placeholder.com/80',
                              nombre: nombreController.text.isNotEmpty ? nombreController.text : 'Nuevo Empleado',
                              telefono: telefonoController.text.isNotEmpty ? telefonoController.text : null,
                              direccion: direccionController.text.isNotEmpty ? direccionController.text : null,
                              ubicacion: ubicacionSeleccionada,
                              cargo: cargoSeleccionado,
                              activo: true,
                            );
                            await _repository.insert(nuevoEmpleado);
                          }
                          Navigator.pop(context);
                          await _cargarEmpleados();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(esEdicion ? 'Empleado actualizado' : 'Empleado agregado'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } on DuplicadoException catch (e) {
                          _mostrarError(e.message);
                        } catch (e) {
                          _mostrarError('Error al guardar empleado: $e');
                        }
                      },
                      child: Text(esEdicion ? 'Guardar Cambios' : 'Agregar Empleado'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _mostrarConfirmacionEliminar(Empleado empleado) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Empleado'),
        content: Text('¿Estás seguro de eliminar a "${empleado.nombre}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminarEmpleado(empleado);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}
