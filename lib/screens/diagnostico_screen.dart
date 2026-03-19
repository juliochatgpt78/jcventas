import 'package:flutter/material.dart';
import 'dart:io';
import '../models/producto.dart';
import '../repositories/producto_repository.dart';
import '../repositories/empleado_repository.dart';
import '../repositories/cliente_repository.dart';
import '../repositories/proveedor_repository.dart';
import '../services/sync_service.dart';
import '../services/config_service.dart';
import '../services/api_service.dart';
import '../database/database_helper.dart';

class DiagnosticoScreen extends StatefulWidget {
  const DiagnosticoScreen({super.key});

  @override
  State<DiagnosticoScreen> createState() => _DiagnosticoScreenState();
}

class _DiagnosticoScreenState extends State<DiagnosticoScreen> {
  final ProductoRepository _repo = ProductoRepository();
  List<Producto> _todosProductos = [];
  List<Producto> _pendientes = [];
  String _logs = '';
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _diagnostico();
  }

  Future<void> _diagnostico() async {
    setState(() {
      _cargando = true;
    });

    final buffer = StringBuffer();
    
    // 1. Información del sistema
    buffer.writeln('=== INFORMACIÓN DEL SISTEMA ===');
    buffer.writeln('Plataforma: ${Platform.operatingSystem}');
    buffer.writeln('Versión: ${Platform.operatingSystemVersion}');
    buffer.writeln('');

    // 2. Verificar configuración
    buffer.writeln('=== CONFIGURACIÓN SERVIDOR ===');
    final config = ConfigService.instance;
    buffer.writeln('IP: ${config.getServerIp()}');
    buffer.writeln('Puerto: ${config.getServerPort()}');
    buffer.writeln('Ruta API: ${config.getApiPath()}');
    buffer.writeln('URL Base: ${config.getBaseUrl()}');
    buffer.writeln('Device ID: ${config.getDeviceId()}');
    buffer.writeln('Offline Mode: ${config.getOfflineMode()}');
    buffer.writeln('');

    // 3. Verificar conexión con servidor
    buffer.writeln('=== CONEXIÓN CON SERVIDOR ===');
    try {
      final conectado = await ApiService.verificarConexion();
      buffer.writeln('Estado: ${conectado ? "✅ CONECTADO" : "❌ SIN CONEXIÓN"}');
      
      final estado = await ApiService.getEstadoConexion();
      buffer.writeln('URL: ${estado['url']}');
      buffer.writeln('Mensaje: ${estado['mensaje']}');
    } catch (e) {
      buffer.writeln('ERROR al verificar: $e');
    }
    buffer.writeln('');

    // 4. Verificar productos en SQLite LOCAL
    buffer.writeln('=== DATOS EN SQLITE LOCAL ===');
    try {
      final productos = await ProductoRepository().getAll();
      final empleados = await EmpleadoRepository().getAll();
      final clientes = await ClienteRepository().getAll();
      final proveedores = await ProveedorRepository().getAll();

      buffer.writeln('Productos: ${productos.length}');
      buffer.writeln('Empleados: ${empleados.length}');
      buffer.writeln('Clientes: ${clientes.length}');
      buffer.writeln('Proveedores: ${proveedores.length}');
      
      _todosProductos = productos;
      
      if (productos.isNotEmpty) {
        buffer.writeln('');
        buffer.writeln('Primeros 5 productos:');
        for (var i = 0; i < productos.length && i < 5; i++) {
          final p = productos[i];
          buffer.writeln('  - ID:${p.id} "${p.nombre}" Stock:${p.stock} ServerID:${p.serverId ?? "null"}');
        }
      }
    } catch (e) {
      buffer.writeln('❌ ERROR al leer SQLite: $e');
    }
    buffer.writeln('');

    // 5. Verificar productos pendientes de sincronizar
    buffer.writeln('=== PENDIENTES DE SINCRONIZAR ===');
    _pendientes = await _repo.getPendientesSync();
    buffer.writeln('Total pendientes: ${_pendientes.length}');
    
    for (var p in _pendientes) {
      buffer.writeln('  - ID:${p.id} Nombre:"${p.nombre}"');
    }
    buffer.writeln('');

    setState(() {
      _logs = buffer.toString();
      _cargando = false;
    });
  }

  Future<void> _forzarSincronizacion() async {
    setState(() {
      _cargando = true;
    });

    final buffer = StringBuffer();
    buffer.writeln('=== FORZANDO SINCRONIZACIÓN ===');
    buffer.writeln('Timestamp: ${DateTime.now()}');
    buffer.writeln('');

    try {
      // Verificar conexión primero
      buffer.writeln('1. Verificando conexión con servidor...');
      final conectado = await SyncService.instance.sincronizarTodo();
      buffer.writeln('   Resultado: ${conectado.exito}');
      buffer.writeln('   Mensaje: ${conectado.mensaje}');
      buffer.writeln('   Subidos: ${conectado.totalSubidos}');
      buffer.writeln('   Descargados: ${conectado.totalDescargados}');
      
      // Recargar productos pendientes después
      buffer.writeln('');
      buffer.writeln('2. Recargando productos pendientes...');
      final pendientes = await _repo.getPendientesSync();
      buffer.writeln('   Pendientes restantes: ${pendientes.length}');
      
      if (pendientes.isNotEmpty) {
        buffer.writeln('   Productos que no se sincronizaron:');
        for (var p in pendientes) {
          buffer.writeln('     - ID:${p.id} "${p.nombre}"');
        }
      } else {
        buffer.writeln('   ✅ Todos los productos sincronizados');
      }
      
    } catch (e, stack) {
      buffer.writeln('❌ ERROR: $e');
      buffer.writeln('Stack: $stack');
    }

    setState(() {
      _logs = buffer.toString();
      _cargando = false;
    });
  }

  Future<void> _limpiarBaseDeDatos() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Limpiar Base de Datos'),
        content: const Text(
          '¿Estás seguro de eliminar TODOS los datos locales?\n\n'
          'Esto borrará:\n'
          '- Productos\n'
          '- Empleados\n'
          '- Clientes\n'
          '- Proveedores\n'
          '- Ventas y Compras\n\n'
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sí, Limpiar Todo', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() {
      _cargando = true;
    });

    final buffer = StringBuffer();
    buffer.writeln('=== LIMPIANDO BASE DE DATOS ===');
    buffer.writeln('Timestamp: ${DateTime.now()}');
    buffer.writeln('');

    try {
      // Limpiar todas las tablas
      await DatabaseHelper.instance.limpiarTodasLasTablas();
      buffer.writeln('✅ Base de datos local limpiada exitosamente');
      buffer.writeln('');

      // Recargar diagnóstico
      buffer.writeln('=== ESTADO ACTUAL ===');
      final productos = await ProductoRepository().getAll();
      final empleados = await EmpleadoRepository().getAll();
      final clientes = await ClienteRepository().getAll();
      final proveedores = await ProveedorRepository().getAll();

      buffer.writeln('Productos: ${productos.length}');
      buffer.writeln('Empleados: ${empleados.length}');
      buffer.writeln('Clientes: ${clientes.length}');
      buffer.writeln('Proveedores: ${proveedores.length}');
      buffer.writeln('');
      buffer.writeln('🎉 La base de datos está vacía lista para nuevos datos');

    } catch (e) {
      buffer.writeln('❌ ERROR al limpiar: $e');
    }

    setState(() {
      _logs = buffer.toString();
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnóstico de Sincronización'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _diagnostico,
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Botón forzar sincronización
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _forzarSincronizacion,
                    icon: const Icon(Icons.sync),
                    label: const Text('Forzar Sincronización'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ),
                // Botón limpiar base de datos
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ElevatedButton.icon(
                    onPressed: _limpiarBaseDeDatos,
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Limpiar Base de Datos Local'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Logs
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _logs,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          color: Colors.green,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
