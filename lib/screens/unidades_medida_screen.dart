import 'package:flutter/material.dart';
import '../models/unidad_medida.dart';
import '../repositories/unidad_medida_repository.dart';

class UnidadesMedidaScreen extends StatefulWidget {
  const UnidadesMedidaScreen({super.key});

  @override
  State<UnidadesMedidaScreen> createState() => _UnidadesMedidaScreenState();
}

class _UnidadesMedidaScreenState extends State<UnidadesMedidaScreen> {
  final UnidadMedidaRepository _repository = UnidadMedidaRepository();
  List<UnidadMedida> _unidades = [];
  bool _isLoading = false;
  bool _mostrarInactivas = false;

  @override
  void initState() {
    super.initState();
    _cargarUnidades();
  }

  Future<void> _cargarUnidades() async {
    setState(() => _isLoading = true);
    try {
      await _repository.inicializarUnidadesPorDefecto();
      final unidades = await _repository.getAll(soloActivas: !_mostrarInactivas);
      setState(() {
        _unidades = unidades;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarError('Error al cargar unidades: $e');
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  void _mostrarFormulario({UnidadMedida? unidad}) {
    final esEdicion = unidad != null;
    final codigoController = TextEditingController(text: unidad?.codigo ?? '');
    final nombreController = TextEditingController(text: unidad?.nombre ?? '');
    final descripcionController = TextEditingController(text: unidad?.descripcion ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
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
              esEdicion ? 'Editar Unidad de Medida' : 'Nueva Unidad de Medida',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: codigoController,
              decoration: const InputDecoration(
                labelText: 'Código *',
                border: OutlineInputBorder(),
                hintText: 'Ej: KG, UND, LT',
                helperText: 'Código corto en mayúsculas',
              ),
              textCapitalization: TextCapitalization.characters,
              maxLength: 10,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nombreController,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                border: OutlineInputBorder(),
                hintText: 'Ej: Kilogramo, Unidad, Litro',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descripcionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
                hintText: 'Descripción opcional de la unidad',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final codigo = codigoController.text.trim().toUpperCase();
                  final nombre = nombreController.text.trim();
                  final descripcion = descripcionController.text.trim();

                  if (codigo.isEmpty || nombre.isEmpty) {
                    _mostrarError('El código y nombre son requeridos');
                    return;
                  }

                  try {
                    if (esEdicion && unidad.id != null) {
                      final actualizada = unidad.copyWith(
                        codigo: codigo,
                        nombre: nombre,
                        descripcion: descripcion.isNotEmpty ? descripcion : null,
                      );
                      await _repository.update(actualizada);
                    } else {
                      final nueva = UnidadMedida(
                        codigo: codigo,
                        nombre: nombre,
                        descripcion: descripcion.isNotEmpty ? descripcion : null,
                      );
                      await _repository.insert(nueva);
                    }

                    Navigator.pop(context);
                    await _cargarUnidades();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(esEdicion ? 'Unidad actualizada' : 'Unidad agregada'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    _mostrarError('Error al guardar: $e');
                  }
                },
                child: Text(esEdicion ? 'Guardar Cambios' : 'Agregar Unidad'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleActivo(UnidadMedida unidad) async {
    try {
      await _repository.toggleActivo(unidad.id!, !unidad.activo);
      await _cargarUnidades();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(!unidad.activo ? 'Unidad activada' : 'Unidad desactivada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _mostrarError('Error al cambiar estado: $e');
    }
  }

  Future<void> _eliminarUnidad(UnidadMedida unidad) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Estás seguro de eliminar "${unidad.nombre}" (${unidad.codigo})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && unidad.id != null) {
      try {
        await _repository.delete(unidad.id!);
        await _cargarUnidades();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unidad eliminada'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        _mostrarError('Error al eliminar: $e');
      }
    }
  }

  Future<void> _restaurarUnidadesPorDefecto() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar unidades por defecto'),
        content: const Text(
          'Esto agregará todas las unidades de medida predefinidas que no existan aún. '
          'Las unidades personalizadas no se verán afectadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        await _repository.inicializarUnidadesPorDefecto();
        await _cargarUnidades();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unidades por defecto restauradas'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        _mostrarError('Error al restaurar: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Unidades de Medida'),
        actions: [
          // Toggle mostrar inactivas
          TextButton.icon(
            onPressed: () {
              setState(() => _mostrarInactivas = !_mostrarInactivas);
              _cargarUnidades();
            },
            icon: Icon(
              _mostrarInactivas ? Icons.visibility_off : Icons.visibility,
              color: Colors.white,
            ),
            label: Text(
              _mostrarInactivas ? 'Ocultar inactivas' : 'Ver inactivas',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          // Menú de opciones
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'restaurar') {
                _restaurarUnidadesPorDefecto();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'restaurar',
                child: Row(
                  children: [
                    Icon(Icons.restore, size: 20),
                    SizedBox(width: 8),
                    Text('Restaurar unidades por defecto'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _unidades.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.straighten, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'No hay unidades de medida',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _restaurarUnidadesPorDefecto,
                        icon: const Icon(Icons.restore),
                        label: const Text('Restaurar unidades por defecto'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _unidades.length,
                  itemBuilder: (context, index) {
                    final unidad = _unidades[index];
                    return _buildUnidadCard(unidad);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nueva Unidad'),
      ),
    );
  }

  Widget _buildUnidadCard(UnidadMedida unidad) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: unidad.activo ? 2 : 0,
      color: unidad.activo ? null : Colors.grey[200],
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: unidad.activo ? Colors.blue : Colors.grey,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              unidad.codigo,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
        title: Text(
          unidad.nombre,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: unidad.activo ? null : Colors.grey,
            decoration: unidad.activo ? null : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (unidad.descripcion != null && unidad.descripcion!.isNotEmpty)
              Text(
                unidad.descripcion!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: unidad.activo ? Colors.grey[600] : Colors.grey,
                ),
              ),
            if (!unidad.activo)
              const Text(
                'Inactiva',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Botón activar/desactivar
            IconButton(
              onPressed: () => _toggleActivo(unidad),
              icon: Icon(
                unidad.activo ? Icons.visibility_off : Icons.visibility,
                color: unidad.activo ? Colors.orange : Colors.green,
              ),
              tooltip: unidad.activo ? 'Desactivar' : 'Activar',
            ),
            // Botón editar
            IconButton(
              onPressed: () => _mostrarFormulario(unidad: unidad),
              icon: const Icon(Icons.edit, color: Colors.blue),
              tooltip: 'Editar',
            ),
            // Botón eliminar
            IconButton(
              onPressed: () => _eliminarUnidad(unidad),
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'Eliminar',
            ),
          ],
        ),
      ),
    );
  }
}
