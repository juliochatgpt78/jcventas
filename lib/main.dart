import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'database/database_helper.dart';
import 'screens/home_screen.dart';
import 'services/config_service.dart';
import 'services/sync_service.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Error? initError;
  bool sincronizado = false;

  try {
    // Inicializar ConfigService primero (funciona en todas las plataformas)
    await ConfigService.instance.init();
    
    // Solo intentar inicializar SQLite en plataformas móviles y desktop
    if (!kIsWeb) {
      await DatabaseHelper.instance.database;
      
      // Sincronización automática al inicio (ESPERAR a que termine)
      sincronizado = await _sincronizarInicial();
    }
  } catch (e) {
    initError = e is Error ? e : FlutterError(e.toString());
    debugPrint('Error al inicializar: $e');
  }

  runApp(MyApp(initError: initError, sincronizado: sincronizado));
}

/// Sincronización inicial al abrir la app - DESCARGA datos de MariaDB
Future<bool> _sincronizarInicial() async {
  try {
    debugPrint('🔄 Iniciando sincronización con MariaDB...');
    
    // Verificar conexión con timeout
    final conectado = await ApiService.verificarConexion().timeout(
      const Duration(seconds: 5),
      onTimeout: () => false,
    );
    
    if (!conectado) {
      debugPrint('⚠️ Sin conexión a MariaDB - usando datos locales si existen');
      return false;
    }
    
    debugPrint('✅ Conectado a MariaDB, descargando datos...');
    final resultado = await SyncService.instance.sincronizarTodo();
    
    if (resultado.exito) {
      debugPrint('✅ Sincronización completada:');
      debugPrint('   - Productos: ${resultado.productosDescargados} descargados');
      debugPrint('   - Clientes: ${resultado.clientesDescargados} descargados');
      debugPrint('   - Empleados: ${resultado.empleadosDescargados} descargados');
      debugPrint('   - Proveedores: ${resultado.proveedoresDescargados} descargados');
      return true;
    } else {
      debugPrint('⚠️ Sincronización falló: ${resultado.mensaje}');
      return false;
    }
  } catch (e) {
    debugPrint('❌ Error en sincronización inicial: $e');
    return false;
  }
}

/// Observer para monitorear cambios de navegación
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

class MyApp extends StatelessWidget {
  final Error? initError;
  final bool sincronizado;

  const MyApp({super.key, this.initError, this.sincronizado = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JC Ventas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: initError != null && !kIsWeb
          ? ErrorScreen(error: initError!)
          : const HomeScreen(),
      navigatorObservers: [routeObserver],
    );
  }
}

class ErrorScreen extends StatelessWidget {
  final Error error;

  const ErrorScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    final esErrorSqflite = error.toString().contains('sqflite') ||
        error.toString().contains('database') ||
        error.toString().contains('MissingPluginException');

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red,
              ),
              const SizedBox(height: 24),
              Text(
                esErrorSqflite
                    ? 'SQLite no disponible'
                    : 'Error al inicializar la app',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                esErrorSqflite
                    ? kIsWeb
                        ? 'La base de datos SQLite no está disponible en la versión web.\n\nPara usar la app con datos persistentes, ejecuta la versión Windows o Android:\n\nflutter run -d windows\no\nflutter run -d android'
                        : 'Error al inicializar la base de datos. Intenta reiniciar la app.'
                    : 'Error: ${error.toString()}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  // Reintentar
                  main();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
