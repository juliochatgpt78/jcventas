import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/config_service.dart';
import '../services/api_service.dart';
import 'unidades_medida_screen.dart';

/// Pantalla de configuración del servidor y aplicación
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ipController = TextEditingController();
  final _portController = TextEditingController();
  final _pathController = TextEditingController();

  bool _offlineMode = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String _deviceId = '';
  DateTime? _lastSync;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    setState(() {
      _isLoading = true;
    });

    // Cargar configuración real desde ConfigService
    final config = ConfigService.instance;
    
    setState(() {
      _ipController.text = config.getServerIp();
      _portController.text = config.getServerPort();
      _pathController.text = config.getApiPath();
      _offlineMode = config.getOfflineMode();
      _deviceId = config.getDeviceId();
      _lastSync = config.getLastSync();
      _isLoading = false;
    });
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    // Guardar en ConfigService
    final config = ConfigService.instance;
    await config.setServerIp(_ipController.text);
    await config.setServerPort(_portController.text);
    await config.setApiPath(_pathController.text);
    await config.setOfflineMode(_offlineMode);

    setState(() {
      _isSaving = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuración guardada'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Primero guardar la configuración actual temporalmente
      final config = ConfigService.instance;
      await config.setServerIp(_ipController.text);
      await config.setServerPort(_portController.text);
      await config.setApiPath(_pathController.text);

      // Verificar conexión real
      final conectado = await ApiService.verificarConexion();

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(conectado 
              ? '✅ Conexión exitosa al servidor' 
              : '❌ No se pudo conectar al servidor'),
            backgroundColor: conectado ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error de conexión: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _resetConfig() async {
    // Restablecer valores por defecto en ConfigService
    await ConfigService.instance.resetToDefaults();
    
    // Recargar la configuración
    await _loadConfig();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuración restablecida'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  Future<void> _copyDeviceId() async {
    await Clipboard.setData(ClipboardData(text: _deviceId));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Device ID copiado al portapapeles'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sección: Servidor
                    _buildSectionTitle('Configuración del Servidor'),
                    const SizedBox(height: 8),
                    _buildInfoCard(
                      'Esta configuración permite conectar la app con tu servidor WAMP/XAMPP. '
                      'Asegúrate de que el PC y este dispositivo estén en la misma red WiFi.',
                    ),
                    const SizedBox(height: 16),
                    
                    // IP
                    TextFormField(
                      controller: _ipController,
                      decoration: const InputDecoration(
                        labelText: 'IP del Servidor',
                        hintText: 'Ej: 192.168.1.50',
                        prefixIcon: Icon(Icons.computer),
                        border: OutlineInputBorder(),
                        helperText: 'IP de la computadora con WAMP',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa la IP del servidor';
                        }
                        // Validación simple de IP
                        final ipRegex = RegExp(r'^(\d{1,3}\.){3}\d{1,3}$');
                        if (!ipRegex.hasMatch(value)) {
                          return 'Formato de IP inválido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Puerto
                    TextFormField(
                      controller: _portController,
                      decoration: const InputDecoration(
                        labelText: 'Puerto',
                        hintText: 'Ej: 80',
                        prefixIcon: Icon(Icons.settings_ethernet),
                        border: OutlineInputBorder(),
                        helperText: '80 para HTTP, 443 para HTTPS',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa el puerto';
                        }
                        final port = int.tryParse(value);
                        if (port == null || port < 1 || port > 65535) {
                          return 'Puerto inválido (1-65535)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Ruta API
                    TextFormField(
                      controller: _pathController,
                      decoration: const InputDecoration(
                        labelText: 'Ruta de la API',
                        hintText: 'Ej: jcventas-api',
                        prefixIcon: Icon(Icons.folder),
                        border: OutlineInputBorder(),
                        helperText: 'Nombre de la carpeta en www/',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa la ruta de la API';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // URL resultante
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'URL de conexión:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'http://${_ipController.text}:${_portController.text}/${_pathController.text}',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Botones de acción
                    Row(
                      children: [
                        // Botón Probar Conexión
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isLoading ? null : _testConnection,
                            icon: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.network_check),
                            label: const Text('Probar Conexión'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Botón Restablecer
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _resetConfig,
                            icon: const Icon(Icons.restore),
                            label: const Text('Restablecer'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Sección: Configuración de Productos
                    _buildSectionTitle('Configuración de Productos'),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: const Icon(Icons.straighten, color: Colors.blue),
                      title: const Text('Unidades de Medida'),
                      subtitle: const Text(
                        'Gestiona las unidades de medida disponibles para los productos',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UnidadesMedidaScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Sección: Modo Offline
                    _buildSectionTitle('Modo de Trabajo'),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: const Text('Modo Offline'),
                      subtitle: const Text(
                        'Cuando está activado, la app funciona sin conexión al servidor. '
                        'Los datos se guardan localmente y se sincronizarán cuando haya conexión.',
                      ),
                      value: _offlineMode,
                      onChanged: (value) {
                        setState(() {
                          _offlineMode = value;
                        });
                      },
                      secondary: Icon(
                        _offlineMode ? Icons.cloud_off : Icons.cloud,
                        color: _offlineMode ? Colors.orange : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Sección: Información del Dispositivo
                    _buildSectionTitle('Información del Dispositivo'),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: const Icon(Icons.phone_android),
                      title: const Text('Device ID'),
                      subtitle: Text(
                        _deviceId.length > 30 
                            ? '${_deviceId.substring(0, 30)}...' 
                            : _deviceId,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy),
                        onPressed: _copyDeviceId,
                        tooltip: 'Copiar Device ID',
                      ),
                    ),
                    if (_lastSync != null)
                      ListTile(
                        leading: const Icon(Icons.sync),
                        title: const Text('Última Sincronización'),
                        subtitle: Text(
                          '${_lastSync!.day}/${_lastSync!.month}/${_lastSync!.year} ${_lastSync!.hour}:${_lastSync!.minute.toString().padLeft(2, '0')}',
                        ),
                      ),
                    const SizedBox(height: 32),
                    
                    // Botón Guardar
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveConfig,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? 'Guardando...' : 'Guardar Configuración'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }
  
  Widget _buildInfoCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.amber.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: Colors.amber.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
