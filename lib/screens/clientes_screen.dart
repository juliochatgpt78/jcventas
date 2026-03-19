import 'package:flutter/material.dart';
import '../models/cliente.dart';
import '../repositories/cliente_repository.dart';
import '../exceptions/duplicado_exception.dart';
import '../services/sync_service.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  // Repositorio
  final ClienteRepository _repository = ClienteRepository();

  // Lista de clientes
  List<Cliente> _clientes = [];
  List<Cliente> _clientesFiltrados = [];
  bool _isLoading = false;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  Future<void> _cargarClientes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Intentar sincronizar clientes del servidor (no bloqueante)
      print('🔄 Descargando clientes desde MariaDB...');
      try {
        await SyncService.instance.sincronizarClientes();
      } catch (syncError) {
        print('⚠️ Sincronización falló (usando datos locales): $syncError');
        // No mostrar error de sincronización al usuario, continuar con datos locales
      }
      
      // 2. Siempre cargar clientes desde SQLite (incluso si sincronización falló)
      final clientes = await _repository.getAll();
      print('👥 Clientes cargados desde SQLite: ${clientes.length}');
      
      setState(() {
        _clientes = clientes;
        _aplicarFiltros();
      });
    } catch (e, stack) {
      print('❌ Error cargando clientes: $e');
      print('Stack: $stack');
      _mostrarError('Error al cargar clientes: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _aplicarFiltros() {
    var lista = List<Cliente>.from(_clientes);

    if (_busqueda.isNotEmpty) {
      lista = lista.where((c) {
        return c.nombre.toLowerCase().contains(_busqueda.toLowerCase()) ||
               (c.documento?.contains(_busqueda) ?? false) ||
               (c.telefono?.contains(_busqueda) ?? false);
      }).toList();
    }

    setState(() {
      _clientesFiltrados = lista;
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  Future<void> _eliminarCliente(Cliente cliente) async {
    try {
      await _repository.delete(cliente.id!);
      await _cargarClientes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cliente eliminado'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      _mostrarError('Error al eliminar cliente: $e');
    }
  }

  Future<void> _cambiarEstado(Cliente cliente) async {
    try {
      final nuevoEstado = cliente.esActivo ? 'Inactivo' : 'Activo';
      final clienteActualizado = cliente.copyWith(estado: nuevoEstado);
      await _repository.update(clienteActualizado);
      await _cargarClientes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cliente ${nuevoEstado.toLowerCase()}'),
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
    final clientesActivos = _clientes.where((c) => c.esActivo).length;
    final clientesInactivos = _clientes.where((c) => !c.esActivo).length;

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
                      hintText: 'Buscar cliente...',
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
                        _clientes.length.toString(),
                        'Total',
                        Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        clientesActivos.toString(),
                        'Activos',
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        clientesInactivos.toString(),
                        'Inactivos',
                        Colors.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Lista de clientes
                Expanded(
                  child: _clientesFiltrados.isEmpty
                      ? const Center(child: Text('No hay clientes'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _clientesFiltrados.length,
                          itemBuilder: (context, index) {
                            final cliente = _clientesFiltrados[index];
                            return _buildClienteCard(cliente);
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormularioAgregar(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Cliente'),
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

  Widget _buildClienteCard(Cliente cliente) {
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
                  backgroundColor: cliente.esActivo ? Colors.teal[100] : Colors.grey[300],
                  child: Icon(
                    Icons.person,
                    color: cliente.esActivo ? Colors.teal : Colors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cliente.nombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (cliente.documento != null)
                        Text(
                          'Doc: ${cliente.documento}',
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
                    color: cliente.esActivo ? Colors.green[100] : Colors.red[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    cliente.estado,
                    style: TextStyle(
                      color: cliente.esActivo ? Colors.green[700] : Colors.red[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'editar') {
                      _mostrarFormularioEditar(cliente);
                    } else if (value == 'eliminar') {
                      _mostrarConfirmacionEliminar(cliente);
                    } else if (value == 'cambiar_estado') {
                      _cambiarEstado(cliente);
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
                            cliente.esActivo ? Icons.block : Icons.check_circle,
                            size: 20,
                            color: cliente.esActivo ? Colors.orange : Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Text(cliente.esActivo ? 'Desactivar' : 'Activar'),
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
                    Icons.phone_outlined,
                    'Teléfono',
                    cliente.telefono ?? 'Sin teléfono',
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    Icons.email_outlined,
                    'Email',
                    cliente.email ?? 'Sin email',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildInfoItem(
              Icons.location_on_outlined,
              'Dirección',
              cliente.direccion ?? 'Sin dirección',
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
      builder: (context) => _buildFormularioCliente(),
    );
  }

  void _mostrarFormularioEditar(Cliente cliente) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildFormularioCliente(cliente: cliente),
    );
  }

  void _mostrarConfirmacionEliminar(Cliente cliente) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Cliente'),
        content: Text('¿Estás seguro de eliminar a "${cliente.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminarCliente(cliente);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioCliente({Cliente? cliente}) {
    final esEdicion = cliente != null;
    final nombreController = TextEditingController(text: esEdicion ? cliente.nombre : '');
    final telefonoController = TextEditingController(text: esEdicion ? cliente.telefono ?? '' : '');
    final emailController = TextEditingController(text: esEdicion ? cliente.email ?? '' : '');
    final direccionController = TextEditingController(text: esEdicion ? cliente.direccion ?? '' : '');
    final documentoController = TextEditingController(text: esEdicion ? cliente.documento ?? '' : '');

    // Solo CI como tipo de documento
    const String tipoDocumento = 'CI';

    return StatefulBuilder(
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
                esEdicion ? 'Editar Cliente' : 'Nuevo Cliente',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Nombre Completo / Empresa',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                controller: nombreController,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  // Tipo de documento fijo como CI
                  Container(
                    width: 100,
                    decoration: const BoxDecoration(),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Tipo',
                        border: OutlineInputBorder(),
                      ),
                      child: Text(
                        tipoDocumento,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      decoration: const InputDecoration(
                        labelText: 'Número Documento',
                        border: OutlineInputBorder(),
                      ),
                      controller: documentoController,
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
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      if (esEdicion) {
                        final clienteActualizado = cliente.copyWith(
                          nombre: nombreController.text.isNotEmpty ? nombreController.text : cliente.nombre,
                          telefono: telefonoController.text.isNotEmpty ? telefonoController.text : null,
                          email: emailController.text.isNotEmpty ? emailController.text : null,
                          direccion: direccionController.text.isNotEmpty ? direccionController.text : null,
                          documento: documentoController.text.isNotEmpty ? documentoController.text : null,
                          tipoDocumento: tipoDocumento,
                        );
                        await _repository.update(clienteActualizado);
                      } else {
                        final nuevoCliente = Cliente(
                          nombre: nombreController.text.isNotEmpty ? nombreController.text : 'Nuevo Cliente',
                          telefono: telefonoController.text.isNotEmpty ? telefonoController.text : null,
                          email: emailController.text.isNotEmpty ? emailController.text : null,
                          direccion: direccionController.text.isNotEmpty ? direccionController.text : null,
                          documento: documentoController.text.isNotEmpty ? documentoController.text : null,
                          tipoDocumento: tipoDocumento,
                          estado: 'Activo',
                        );
                        await _repository.insert(nuevoCliente);
                      }
                      Navigator.pop(context);
                      await _cargarClientes();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(esEdicion ? 'Cliente actualizado' : 'Cliente agregado'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } on DuplicadoException catch (e) {
                      _mostrarError(e.message);
                    } catch (e) {
                      _mostrarError('Error al guardar cliente: $e');
                    }
                  },
                  child: Text(esEdicion ? 'Guardar Cambios' : 'Agregar Cliente'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
