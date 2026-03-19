import 'package:flutter/material.dart';
import '../repositories/producto_repository.dart';
import '../repositories/cliente_repository.dart';
import '../repositories/empleado_repository.dart';
import '../repositories/venta_repository.dart';
import 'ventas_screen.dart';
import 'productos_screen.dart';
import 'compras_screen.dart';
import 'clientes_screen.dart';
import 'empleados_screen.dart';
import 'reportes_screen.dart';
import 'proveedores_screen.dart';
import 'settings_screen.dart';
import 'sync_screen.dart';
import 'diagnostico_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Repositorios
  final ProductoRepository _productoRepo = ProductoRepository();
  final ClienteRepository _clienteRepo = ClienteRepository();
  final EmpleadoRepository _empleadoRepo = EmpleadoRepository();
  final VentaRepository _ventaRepo = VentaRepository();

  // Estadísticas
  int _totalProductos = 0;
  int _totalClientes = 0;
  int _totalEmpleados = 0;
  double _ventasHoy = 0;
  bool _cargandoStats = true;

  @override
  void initState() {
    super.initState();
    _cargarEstadisticas();
  }

  Future<void> _cargarEstadisticas() async {
    try {
      final productos = await _productoRepo.getAll();
      final clientes = await _clienteRepo.getAll();
      final empleados = await _empleadoRepo.getAll();
      final ventas = await _ventaRepo.getAll();

      // Calcular ventas de hoy
      final hoy = DateTime.now();
      final inicioHoy = DateTime(hoy.year, hoy.month, hoy.day);
      final ventasHoy = ventas.where((v) {
        final fechaVenta = DateTime.tryParse(v.fecha);
        return fechaVenta != null &&
               fechaVenta.year == inicioHoy.year &&
               fechaVenta.month == inicioHoy.month &&
               fechaVenta.day == inicioHoy.day;
      });
      final totalVentasHoy = ventasHoy.fold(0.0, (sum, v) => sum + v.totalVentas);

      setState(() {
        _totalProductos = productos.length;
        _totalClientes = clientes.length;
        _totalEmpleados = empleados.length;
        _ventasHoy = totalVentasHoy;
        _cargandoStats = false;
      });
    } catch (e) {
      print('❌ Error cargando estadísticas: $e');
      setState(() {
        _cargandoStats = false;
      });
    }
  }
  void _navigateToScreen(Widget screen, String title) {
    Navigator.pop(context); // Cerrar drawer
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(title),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            actions: [
              IconButton(
                icon: const Icon(Icons.sync),
                tooltip: 'Sincronizar',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SyncScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings),
                tooltip: 'Configuración',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: screen,
        ),
      ),
    ).then((_) {
      // Recargar estadísticas al volver
      _cargarEstadisticas();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('JC Ventas'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sincronizar',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SyncScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'JC Ventas',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Sistema de Gestión',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Inicio'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.point_of_sale),
              title: const Text('Ventas'),
              onTap: () => _navigateToScreen(const VentasScreen(), 'Ventas'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: const Text('Compras'),
              onTap: () => _navigateToScreen(const ComprasScreen(), 'Compras'),
            ),
            ListTile(
              leading: const Icon(Icons.inventory),
              title: const Text('Productos'),
              onTap: () => _navigateToScreen(const ProductosScreen(), 'Productos'),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Clientes'),
              onTap: () => _navigateToScreen(const ClientesScreen(), 'Clientes'),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Empleados'),
              onTap: () => _navigateToScreen(const EmpleadosScreen(), 'Empleados'),
            ),
            ListTile(
              leading: const Icon(Icons.local_shipping),
              title: const Text('Proveedores'),
              onTap: () => _navigateToScreen(const ProveedoresScreen(), 'Proveedores'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Reportes'),
              onTap: () => _navigateToScreen(const ReportesScreen(), 'Reportes'),
            ),
            ListTile(
              leading: const Icon(Icons.sync),
              title: const Text('Sincronización'),
              onTap: () => _navigateToScreen(const SyncScreen(), 'Sincronización'),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Configuración'),
              onTap: () => _navigateToScreen(const SettingsScreen(), 'Configuración'),
            ),
            ListTile(
              leading: const Icon(Icons.bug_report, color: Colors.orange),
              title: const Text('Diagnóstico', style: TextStyle(color: Colors.orange)),
              onTap: () => _navigateToScreen(const DiagnosticoScreen(), 'Diagnóstico'),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _cargarEstadisticas,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Título de bienvenida
            const Text(
              '¡Bienvenido a JC Ventas!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sistema de gestión de ventas, compras y productos',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 32),

            // Accesos rápidos principales
            const Text(
              'Accesos Rápidos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Grid de accesos rápidos
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _buildQuickAction(
                  context,
                  'Nueva Venta',
                  Icons.point_of_sale,
                  Colors.green,
                  () => _navigateToScreen(const VentasScreen(), 'Nueva Venta'),
                ),
                _buildQuickAction(
                  context,
                  'Nueva Compra',
                  Icons.shopping_cart,
                  Colors.orange,
                  () => _navigateToScreen(const ComprasScreen(), 'Nueva Compra'),
                ),
                _buildQuickAction(
                  context,
                  'Ver Productos',
                  Icons.inventory,
                  Colors.blue,
                  () => _navigateToScreen(const ProductosScreen(), 'Productos'),
                ),
                _buildQuickAction(
                  context,
                  'Ver Clientes',
                  Icons.people,
                  Colors.purple,
                  () => _navigateToScreen(const ClientesScreen(), 'Clientes'),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Estadísticas rápidas
            const Text(
              'Estadísticas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Productos',
                    _cargandoStats ? '...' : '$_totalProductos',
                    Icons.inventory,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Clientes',
                    _cargandoStats ? '...' : '$_totalClientes',
                    Icons.people,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Ventas Hoy',
                    _cargandoStats ? '...' : '\$${_ventasHoy.toStringAsFixed(0)}',
                    Icons.trending_up,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Empleados',
                    _cargandoStats ? '...' : '$_totalEmpleados',
                    Icons.person,
                    Colors.purple,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Información del sistema
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Información del Sistema',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Versión', '1.0.0'),
                    _buildInfoRow('Base de Datos', 'SQLite Local'),
                    _buildInfoRow('Modo', 'Desarrollo'),
                    _buildInfoRow('Última Actualización', '2026-03-06'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildQuickAction(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 48,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}