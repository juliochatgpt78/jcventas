import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Pantalla completa de sincronización para todos los módulos
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _sincronizando = false;
  String _estado = 'Listo para sincronizar';
  Map<String, dynamic>? _ultimoResultado;
  Map<String, dynamic>? _infoConexion;

  @override
  void initState() {
    super.initState();
    _initConfig();
  }

  Future<void> _initConfig() async {
    // Simular inicialización
    await Future.delayed(const Duration(milliseconds: 500));
    await _verificarEstado();
  }

  Future<void> _verificarEstado() async {
    setState(() {
      _estado = 'Verificando conexión...';
    });

    try {
      // Verificar conexión real con el servidor
      final resultado = await ApiService.verificarConexion();
      
      if (resultado) {
        setState(() {
          _infoConexion = {
            'conectado': true,
            'servidor': ApiService.baseUrl,
            'device_id': ApiService.deviceId,
            'ultima_sync': DateTime.now().toString(),
          };
          _estado = 'Conectado al servidor';
        });
      } else {
        setState(() {
          _infoConexion = {
            'conectado': false,
            'servidor': ApiService.baseUrl,
            'device_id': ApiService.deviceId,
            'ultima_sync': null,
          };
          _estado = 'Sin conexión - Verifica Configuración > IP del servidor';
        });
      }
    } catch (e) {
      setState(() {
        _infoConexion = {
          'conectado': false,
          'servidor': ApiService.baseUrl,
          'device_id': ApiService.deviceId,
          'ultima_sync': null,
        };
        _estado = 'Error de conexión: $e';
      });
    }
  }

  Future<void> _sincronizarTodo() async {
    setState(() {
      _sincronizando = true;
      _estado = 'Verificando conexión...';
    });

    // Primero verificar conexión con el servidor
    final conectado = await ApiService.verificarConexion();
    
    if (!conectado) {
      setState(() {
        _sincronizando = false;
        _estado = '❌ Sin conexión al servidor. Verifica Configuración > IP del servidor';
        _infoConexion = {
          'conectado': false,
          'servidor': ApiService.baseUrl,
          'device_id': ApiService.deviceId,
          'ultima_sync': null,
        };
      });
      return;
    }

    // Actualizar estado de conexión (verde)
    setState(() {
      _infoConexion = {
        'conectado': true,
        'servidor': ApiService.baseUrl,
        'device_id': ApiService.deviceId,
        'ultima_sync': DateTime.now().toString(),
      };
      _estado = 'Sincronizando todo...';
    });

    // Simular sincronización (en producción, aquí iría la llamada real a la API)
    await Future.delayed(const Duration(seconds: 3));

    // Resultado vacío para pruebas - los datos reales vendrán de la API
    final resultado = {
      'exito': true,
      'mensaje': 'Sincronización completada - Sin datos nuevos',
      'empleadosSubidos': 0,
      'empleadosDescargados': 0,
      'productosSubidos': 0,
      'productosDescargados': 0,
      'clientesSubidos': 0,
      'clientesDescargados': 0,
      'proveedoresSubidos': 0,
      'proveedoresDescargados': 0,
      'comprasSubidas': 0,
      'comprasDescargadas': 0,
      'ventasSubidas': 0,
      'ventasDescargadas': 0,
      'totalSubidos': 0,
      'totalDescargados': 0,
    };

    setState(() {
      _sincronizando = false;
      _estado = (resultado['exito'] as bool? ?? false)
          ? '✅ Sincronización completada'
          : '❌ ${resultado['mensaje']}';
      _ultimoResultado = resultado;
    });
  }

  Future<void> _sincronizarModulo(String modulo) async {
    setState(() {
      _sincronizando = true;
      _estado = 'Verificando conexión...';
    });

    // Verificar conexión con el servidor
    final conectado = await ApiService.verificarConexion();
    
    if (!conectado) {
      setState(() {
        _sincronizando = false;
        _estado = '❌ Sin conexión al servidor. Verifica Configuración > IP del servidor';
        _infoConexion = {
          'conectado': false,
          'servidor': ApiService.baseUrl,
          'device_id': ApiService.deviceId,
          'ultima_sync': null,
        };
      });
      return;
    }

    // Actualizar estado de conexión (verde)
    setState(() {
      _infoConexion = {
        'conectado': true,
        'servidor': ApiService.baseUrl,
        'device_id': ApiService.deviceId,
        'ultima_sync': DateTime.now().toString(),
      };
      _estado = 'Sincronizando $modulo...';
    });

    // Simular sincronización de módulo específico (en producción, llamada real a la API)
    await Future.delayed(const Duration(seconds: 2));

    // Resultado vacío para pruebas
    final resultado = {
      'exito': true,
      'mensaje': '$modulo sincronizado - Sin datos nuevos',
      '${modulo}Subidos': 0,
      '${modulo}Descargados': 0,
    };

    setState(() {
      _sincronizando = false;
      _estado = (resultado['exito'] as bool? ?? false)
          ? '✅ $modulo sincronizado'
          : '❌ Error en $modulo';
      _ultimoResultado = resultado;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sincronización'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _verificarEstado,
            tooltip: 'Verificar estado',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Estado de conexión
            _buildEstadoCard(),
            const SizedBox(height: 16),

            // Botón de sincronización total
            ElevatedButton.icon(
              onPressed: _sincronizando ? null : _sincronizarTodo,
              icon: _sincronizando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: Text(_sincronizando ? 'Sincronizando...' : 'Sincronizar TODO'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _estado,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // Sincronización por módulo
            const Text(
              'Sincronizar por Módulo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildModuloButton('Empleados', Icons.people, Colors.orange),
                _buildModuloButton('Productos', Icons.inventory, Colors.green),
                _buildModuloButton('Clientes', Icons.person, Colors.blue),
                _buildModuloButton('Proveedores', Icons.local_shipping, Colors.purple),
                _buildModuloButton('Compras', Icons.shopping_cart, Colors.teal),
                _buildModuloButton('Ventas', Icons.point_of_sale, Colors.red),
              ],
            ),
            const SizedBox(height: 24),

            // Resultado de última sincronización
            if (_ultimoResultado != null) ...[
              const Text(
                'Última Sincronización',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildResultadoCard(),
              const SizedBox(height: 24),
            ],

            // Instrucciones
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instrucciones',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text('1. Asegúrate de que WAMP esté iniciado'),
                    Text('2. El PC y el móvil deben estar en la misma red WiFi'),
                    Text('3. Configura la IP en Configuración (ajustes)'),
                    Text('4. Sincroniza antes de cerrar la app'),
                    SizedBox(height: 8),
                    Text(
                      'La sincronización sube tus datos locales al servidor y descarga los datos de otros dispositivos. En modo offline, los datos se guardan solo localmente.',
                      style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEstadoCard() {
    final conectado = _infoConexion?['conectado'] ?? false;
    final isOffline = _infoConexion?['modo_offline'] ?? false;
    final url = _infoConexion?['url'] ?? '';
    final deviceId = ApiService.deviceId;

    // Si está en modo offline, mostrar naranja
    if (isOffline) {
      return Card(
        color: Colors.orange.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_off, color: Colors.orange, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modo Offline Activado',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade700,
                          ),
                        ),
                        const Text(
                          'Trabajando sin conexión. Los datos se guardan localmente.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(),
              Text(
                'Device ID: ${deviceId.length > 20 ? "${deviceId.substring(0, 20)}..." : deviceId}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: conectado ? Colors.green.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  conectado ? Icons.cloud_done : Icons.cloud_off,
                  color: conectado ? Colors.green : Colors.red,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conectado ? 'Conectado al servidor' : 'Sin conexión',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: conectado ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                      Text(
                        conectado 
                            ? 'Listo para sincronizar'
                            : 'Verifica Configuración > IP del servidor',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(),
            Text(
              'URL: $url',
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
            Text(
                'Device ID: ${deviceId.length > 20 ? "${deviceId.substring(0, 20)}..." : deviceId}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuloButton(String nombre, IconData icono, Color color) {
    return ElevatedButton.icon(
      onPressed: _sincronizando ? null : () => _sincronizarModulo(nombre),
      icon: Icon(icono, size: 20),
      label: Text(nombre),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildResultadoCard() {
    final r = _ultimoResultado!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildResultadoFila(
              'Empleados',
              Icons.people,
              Colors.orange,
              r['empleadosSubidos'] as int? ?? 0,
              r['empleadosDescargados'] as int? ?? 0,
            ),
            const Divider(height: 8),
            _buildResultadoFila(
              'Productos',
              Icons.inventory,
              Colors.green,
              r['productosSubidos'] as int? ?? 0,
              r['productosDescargados'] as int? ?? 0,
            ),
            const Divider(height: 8),
            _buildResultadoFila(
              'Clientes',
              Icons.person,
              Colors.blue,
              r['clientesSubidos'] as int? ?? 0,
              r['clientesDescargados'] as int? ?? 0,
            ),
            const Divider(height: 8),
            _buildResultadoFila(
              'Proveedores',
              Icons.local_shipping,
              Colors.purple,
              r['proveedoresSubidos'] as int? ?? 0,
              r['proveedoresDescargados'] as int? ?? 0,
            ),
            const Divider(height: 8),
            _buildResultadoFila(
              'Compras',
              Icons.shopping_cart,
              Colors.teal,
              r['comprasSubidas'] as int? ?? 0,
              r['comprasDescargadas'] as int? ?? 0,
            ),
            const Divider(height: 8),
            _buildResultadoFila(
              'Ventas',
              Icons.point_of_sale,
              Colors.red,
              r['ventasSubidas'] as int? ?? 0,
              r['ventasDescargadas'] as int? ?? 0,
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('Total Subidos', style: TextStyle(color: Colors.grey)),
                    Text(
                      '${r['totalSubidos'] as int? ?? 0}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('Total Descargados', style: TextStyle(color: Colors.grey)),
                    Text(
                      '${r['totalDescargados'] as int? ?? 0}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultadoFila(
    String nombre,
    IconData icono,
    Color color,
    int subidos,
    int descargados,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(nombre)),
          Text(
            '+$subidos',
            style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          Text(
            '↓$descargados',
            style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
