import 'package:flutter/material.dart';

class VentasScreen extends StatefulWidget {
  const VentasScreen({super.key});

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen> {
  // Lista de ventas
  final List<Map<String, dynamic>> _ventas = [];

  // Lista de productos disponibles
  // ignore: unused_field
  final List<Map<String, dynamic>> _productosDisponibles = [];

  // Lista de empleados
  final List<Map<String, dynamic>> _empleados = [];

  // ignore: prefer_final_fields
  List<Map<String, dynamic>> _productosVenta = [];
  bool _isLoading = false;

  Map<String, dynamic>? _empleadoSeleccionado;
  final _gastosController = TextEditingController(text: '0.00');
  final _salarioController = TextEditingController(text: '0.00');
  final _notasController = TextEditingController();

  // Controladores para arqueo de caja
  final Map<int, TextEditingController> _arqueoControllers = {
    1000: TextEditingController(text: '0'),
    500: TextEditingController(text: '0'),
    200: TextEditingController(text: '0'),
    100: TextEditingController(text: '0'),
    50: TextEditingController(text: '0'),
    20: TextEditingController(text: '0'),
    10: TextEditingController(text: '0'),
    5: TextEditingController(text: '0'),
    1: TextEditingController(text: '0'),
  };
  final Map<int, FocusNode> _arqueoFocusNodes = {
    1000: FocusNode(),
    500: FocusNode(),
    200: FocusNode(),
    100: FocusNode(),
    50: FocusNode(),
    20: FocusNode(),
    10: FocusNode(),
    5: FocusNode(),
    1: FocusNode(),
  };

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
    });

    // Simular carga de datos
    await Future.delayed(const Duration(milliseconds: 500));

    setState(() {
      _isLoading = false;
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  double get _totalVenta {
    return _productosVenta.fold<double>(
      0,
      (sum, p) => sum + ((p['cantidad'] as int) * (p['precio'] as double)),
    );
  }

  double get _totalNeto {
    final gastos = double.tryParse(_gastosController.text) ?? 0;
    final salario = double.tryParse(_salarioController.text) ?? 0;
    return _totalVenta - gastos - salario;
  }

  int _calcularTotalUnidades() {
    return _productosVenta.fold<int>(
      0,
      (sum, p) => sum + (p['cantidad'] as int),
    );
  }

  Future<void> _guardarVenta() async {
    if (_empleadoSeleccionado == null) {
      _mostrarError('Seleccione un empleado');
      return;
    }
    if (_productosVenta.isEmpty) {
      _mostrarError('Agregue al menos un producto');
      return;
    }

    try {
      // Simular guardado de venta
      final nuevaVenta = {
        'id': _ventas.length + 1,
        'fecha': DateTime.now().toIso8601String().split('T')[0],
        'empleado': _empleadoSeleccionado!['nombre'],
        'gastos': double.tryParse(_gastosController.text) ?? 0,
        'salario': double.tryParse(_salarioController.text) ?? 0,
        'totalVentas': _totalVenta,
        'totalNeto': _totalNeto,
        'notas': _notasController.text,
        'productos': List.from(_productosVenta),
      };

      _ventas.add(nuevaVenta);

      // Limpiar formulario
      setState(() {
        _productosVenta.clear();
        _empleadoSeleccionado = null;
      });
      _gastosController.text = '0.00';
      _salarioController.text = '0.00';
      _notasController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Venta guardada exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _mostrarError('Error al guardar venta: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalNeto = _totalNeto;
    final totalVentas = _totalVenta;
    final totalUnidades = _calcularTotalUnidades();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(76),
            child: TabBar(
              tabs: [
                Tab(icon: Icon(Icons.point_of_sale), text: 'Nueva Venta'),
                Tab(icon: Icon(Icons.history), text: 'Historial'),
                Tab(icon: Icon(Icons.account_balance_wallet), text: 'Arqueo'),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // Tab 1: Nueva Venta
                  _buildNuevaVentaTab(totalNeto, totalVentas, totalUnidades),
                  // Tab 2: Historial
                  _buildHistorialTab(),
                  // Tab 3: Arqueo de Caja
                  _buildArqueoTab(totalNeto),
                ],
              ),
      ),
    );
  }

  Widget _buildNuevaVentaTab(double totalNeto, double totalVentas, int totalUnidades) {
    return Column(
      children: [
        // Controles en una sola fila horizontal: Fecha, Empleado, Gastos, Salario, Nota
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.green[50],
          child: Row(
            children: [
              // Fecha
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    DateTime.now().toString().split(' ')[0],
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Empleado
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<Map<String, dynamic>>(
                  value: _empleadoSeleccionado,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Empleado',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  style: const TextStyle(fontSize: 12),
                  items: _empleados.map((empleado) {
                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: empleado,
                      child: Text(
                        empleado['nombre'],
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black87,  // Color oscuro para mejor contraste
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _empleadoSeleccionado = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Gastos
              Expanded(
                child: TextField(
                  controller: _gastosController,
                  decoration: const InputDecoration(
                    labelText: 'Gastos',
                    prefixText: '\$',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 12),
                  onChanged: (value) {
                    setState(() {
                      double? nuevoValor = double.tryParse(value);
                      if (nuevoValor != null && nuevoValor >= 0) {
                        _gastosController.text = nuevoValor.toStringAsFixed(2);
                      } else if (value.isEmpty) {
                        _gastosController.text = '0.00';
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Salario
              Expanded(
                child: TextField(
                  controller: _salarioController,
                  decoration: const InputDecoration(
                    labelText: 'Salario',
                    prefixText: '\$',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 12),
                  onChanged: (value) {
                    setState(() {
                      double? nuevoValor = double.tryParse(value);
                      if (nuevoValor != null && nuevoValor >= 0) {
                        _salarioController.text = nuevoValor.toStringAsFixed(2);
                      } else if (value.isEmpty) {
                        _salarioController.text = '0.00';
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Notas
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _notasController,
                  decoration: const InputDecoration(
                    labelText: 'Nota',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        // Lista de productos
        Expanded(
          child: _productosVenta.isEmpty
              ? const Center(child: Text('No hay productos disponibles'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _productosVenta.length,
                  itemBuilder: (context, index) {
                    return _buildProductoVentaCard(index);
                  },
                ),
        ),
        // Botón guardar
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 77),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total Ventas: \$${totalVentas.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Total Neto: \$${totalNeto.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: totalNeto >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _guardarVenta,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Guardar', style: TextStyle(fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductoVentaCard(int index) {
    final producto = _productosVenta[index];
    final vendido = producto['cantidad'] as int;

    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Nombre del producto (expandido)
            Expanded(
              flex: 3,
              child: Text(
                producto['nombre'] as String,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            // Cantidad
            SizedBox(
              width: 60,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Cant.',
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  labelStyle: TextStyle(fontSize: 9),
                ),
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
                controller: TextEditingController(text: vendido.toString()),
                onChanged: (value) {
                  setState(() {
                    int? nuevaCantidad = int.tryParse(value);
                    if (nuevaCantidad != null && nuevaCantidad >= 0) {
                      producto['cantidad'] = nuevaCantidad;
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 6),
            // Precio de venta
            SizedBox(
              width: 70,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  prefixText: '\$',
                  labelStyle: TextStyle(fontSize: 9),
                ),
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 11),
                controller: TextEditingController(
                  text: (producto['precio'] as double).toStringAsFixed(2),
                ),
                onChanged: (value) {
                  setState(() {
                    double? nuevoPrecio = double.tryParse(value);
                    if (nuevoPrecio != null && nuevoPrecio >= 0) {
                      producto['precio'] = nuevoPrecio;
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 6),
            // Subtotal
            Container(
              width: 70,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: vendido > 0 ? Colors.green[100] : Colors.grey[200],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '\$${(vendido * (producto['precio'] as double)).toStringAsFixed(2)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: vendido > 0 ? Colors.green[700] : Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorialTab() {
    if (_ventas.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No hay ventas registradas',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _ventas.length,
      itemBuilder: (context, index) {
        final venta = _ventas[index];
        final empleado = _empleados.firstWhere(
          (e) => e['id'] == venta['empleadoId'],
          orElse: () => {'codigo': '', 'nombre': 'Desconocido'},
        );

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            onTap: () => _mostrarDetalleVenta(venta, empleado),
            leading: CircleAvatar(
              backgroundColor: venta['totalNeto'] >= 0 ? Colors.green[100] : Colors.red[100],
              child: Icon(
                Icons.point_of_sale,
                color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
              ),
            ),
            title: Text('Venta - ${venta['fecha']}'),
            subtitle: Text(
              '${empleado['nombre']} | Ventas: \$${venta['totalVentas'].toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,  // Mejor contraste para el subtítulo
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${venta['totalNeto'].toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  void _mostrarDetalleVenta(Map<String, dynamic> venta, Map<String, dynamic> empleado) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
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
              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: venta['totalNeto'] >= 0 ? Colors.green[100] : Colors.red[100],
                    child: Icon(
                      Icons.point_of_sale,
                      color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Venta - ${venta['fecha']}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          empleado['nombre'],
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              // Totales
              Row(
                children: [
                  Expanded(
                    child: _buildResumenItem(
                      'Total Ventas',
                      '\$${venta['totalVentas'].toStringAsFixed(2)}',
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildResumenItem(
                      'Gastos',
                      '\$${venta['gastos'].toStringAsFixed(2)}',
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildResumenItem(
                      'Salario',
                      '\$${venta['salario'].toStringAsFixed(2)}',
                      Colors.purple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: venta['totalNeto'] >= 0 ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TOTAL NETO',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '\$${venta['totalNeto'].toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              if (venta['notas'] != null && venta['notas'].isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notes, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          venta['notas'],
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Productos Vendidos',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // Lista de productos
              Expanded(
                child: ListView.builder(
                  itemCount: (venta['productos'] as List).length,
                  itemBuilder: (context, index) {
                    final producto = (venta['productos'] as List)[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      color: Colors.grey[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                producto['nombre'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${producto['cantidad']} x \$${producto['precio'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '\$${(producto['cantidad'] * producto['precio']).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResumenItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 26),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ============ ARQUEO DE CAJA ============

  double _calcularTotalArqueo() {
    double total = 0;
    _arqueoControllers.forEach((denominacion, controller) {
      int cantidad = int.tryParse(controller.text) ?? 0;
      total += cantidad * denominacion;
    });
    return total;
  }

  void _actualizarArqueo(int denominacion, String valor) {
    setState(() {
      int? cantidad = int.tryParse(valor);
      if (cantidad == null || cantidad < 0) {
        _arqueoControllers[denominacion]?.text = '0';
      }
    });
  }

  void _limpiarArqueo() {
    setState(() {
      for (var controller in _arqueoControllers.values) {
        controller.text = '0';
      }
    });
  }

  Widget _buildArqueoTab(double totalNeto) {
    final totalArqueo = _calcularTotalArqueo();
    final diferencia = totalArqueo - totalNeto;
    final hayDiferencia = diferencia.abs() > 0.01;

    // Denominaciones ordenadas de mayor a menor
    final denominaciones = [1000, 500, 200, 100, 50, 20, 10, 5, 1];

    return Column(
      children: [
        // Header con totales y diferencia (compacto)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildResumenItem(
                      'Total Neto',
                      '\$${totalNeto.toStringAsFixed(2)}',
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildResumenItem(
                      'Total Arqueo',
                      '\$${totalArqueo.toStringAsFixed(2)}',
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Indicador de diferencia
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                      decoration: BoxDecoration(
                        color: hayDiferencia
                            ? (diferencia > 0 ? Colors.orange[50] : Colors.red[50])
                            : Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: hayDiferencia
                              ? (diferencia > 0 ? Colors.orange : Colors.red)
                              : Colors.green,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                hayDiferencia ? Icons.warning : Icons.check_circle,
                                color: hayDiferencia
                                    ? (diferencia > 0 ? Colors.orange : Colors.red)
                                    : Colors.green,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                hayDiferencia ? 'DIF' : 'OK',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: hayDiferencia
                                      ? (diferencia > 0 ? Colors.orange[700] : Colors.red[700])
                                      : Colors.green[700],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '\$${diferencia.abs().toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: hayDiferencia
                                  ? (diferencia > 0 ? Colors.orange[800] : Colors.red[800])
                                  : Colors.green[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Lista de denominaciones
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: denominaciones.length,
            itemBuilder: (context, index) {
              final denominacion = denominaciones[index];
              final controller = _arqueoControllers[denominacion]!;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // Icono del billete/moneda
                      Container(
                        width: 60,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _getColorForDenominacion(denominacion),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 51),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '\$$denominacion',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: denominacion >= 1000 ? 12 : 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Campo de cantidad
                      Expanded(
                        child: TextField(
                          controller: controller,
                          focusNode: _arqueoFocusNodes[denominacion],
                          decoration: const InputDecoration(
                            labelText: 'Cantidad',
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          onChanged: (value) => _actualizarArqueo(denominacion, value),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Subtotal
                      Container(
                        width: 100,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: controller.text.isNotEmpty && int.tryParse(controller.text)! > 0
                              ? Colors.green[100]
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Subtotal',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              '\$${(int.tryParse(controller.text) ?? 0 * denominacion).toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: controller.text.isNotEmpty && int.tryParse(controller.text)! > 0
                                    ? Colors.green[700]
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        // Botón limpiar (compacto)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 77),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _limpiarArqueo,
              icon: const Icon(Icons.clear_all, size: 18),
              label: const Text('Limpiar Arqueo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getColorForDenominacion(int denominacion) {
    switch (denominacion) {
      case 1000:
        return Colors.purple[700]!;
      case 500:
        return Colors.brown[600]!;
      case 200:
        return Colors.blue[700]!;
      case 100:
        return Colors.red[700]!;
      case 50:
        return Colors.pink[600]!;
      case 20:
        return Colors.teal[600]!;
      case 10:
        return Colors.indigo[600]!;
      case 5:
        return Colors.orange[700]!;
      case 1:
        return Colors.cyan[600]!;
      default:
        return Colors.grey[700]!;
    }
  }
}
