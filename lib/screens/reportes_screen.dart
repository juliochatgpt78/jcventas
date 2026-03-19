import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Fecha seleccionada para reportes
  DateTime _fechaSeleccionada = DateTime.now();

  // Variables para resumen general (inician en 0 para pruebas)
  final int _cantidadCompras = 0;
  final int _cantidadVentas = 0;

  // Lista de ventas del día
  final List<Map<String, dynamic>> _ventasDelDia = [];

  // Resumen financiero (inicia en 0 para pruebas)
  final Map<String, dynamic> _resumenFinanciero = {
    'totalVentas': 0.0,
    'totalCompras': 0.0,
    'totalGastos': 0.0,
    'totalSalarios': 0.0,
    'totalNeto': 0.0,
    'margenGanancia': 0.0,
    'totalTransacciones': 0,
    'promedioVenta': 0.0,
  };

  // Lista de productos top
  final List<Map<String, dynamic>> _productosTop = [];

  // Lista de empleados top
  final List<Map<String, dynamic>> _empleadosTop = [];

  bool _isLoading = false;

  // Variables adicionales para análisis financiero
  Map<String, dynamic>? _resumenPeriodoAnterior;
  final bool _comparandoPeriodos = false;
  DateTimeRange? _rangoSeleccionado;
  DateTimeRange? _rangoRendimiento;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _cargarDatos();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
    });

    // Simular carga de datos
    await Future.delayed(const Duration(milliseconds: 1000));

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (fecha != null) {
      setState(() {
        _fechaSeleccionada = fecha;
      });
      _cargarDatos();
    }
  }

  Future<void> _seleccionarRango() async {
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _rangoSeleccionado ?? DateTimeRange(
        start: DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now(),
      ),
    );

    if (rango != null) {
      setState(() {
        _rangoSeleccionado = rango;
      });
      _cargarDatos();
    }
  }

  Future<void> _seleccionarRangoRendimiento() async {
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _rangoRendimiento ?? DateTimeRange(
        start: DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now(),
      ),
    );

    if (rango != null) {
      setState(() {
        _rangoRendimiento = rango;
      });
      _cargarRendimiento();
    }
  }

  Future<void> _cargarRendimiento() async {
    setState(() {
      _isLoading = true;
    });

    // Simular carga de datos de rendimiento
    await Future.delayed(const Duration(milliseconds: 1000));

    setState(() {
      _isLoading = false;
    });
  }

  String _formatearMoneda(double valor) {
    return NumberFormat.currency(
      locale: 'es',
      symbol: '',
      decimalDigits: 2,
    ).format(valor).trim();
  }

  Widget _buildResumenItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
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

  // NUEVO: Tab de Resumen General
  Widget _buildResumenGeneralTab() {
    // Calcular utilidad bruta (ventas - compras)
    final utilidadBruta = _resumenFinanciero['totalVentas'] - _resumenFinanciero['totalCompras'];
    final utilidadNeta = _resumenFinanciero['totalNeto'] - _resumenFinanciero['totalCompras'];

    // Período seleccionado
    String tituloPeriodo;
    final inicio = DateFormat('dd/MM/yy').format(_fechaSeleccionada);
    final fin = DateFormat('dd/MM/yy').format(DateTime.now());
    tituloPeriodo = '$inicio - $fin';

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: CustomScrollView(
        slivers: [
          // Header del período
          SliverToBoxAdapter(
            child: Container(
              color: Colors.indigo[800],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tituloPeriodo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _seleccionarFecha,
                    icon: const Icon(Icons.filter_list, color: Colors.white, size: 16),
                    label: const Text(
                      'Filtrar',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Cards principales
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // COMPRAS
                  _buildResumenCardGeneral(
                    'COMPRAS',
                    '\$${_formatearMoneda(_resumenFinanciero['totalCompras'])}',
                    '$_cantidadCompras compras',
                    Icons.shopping_cart,
                    Colors.orange,
                  ),
                  const SizedBox(height: 12),

                  // VENTAS
                  _buildResumenCardGeneral(
                    'VENTAS',
                    '\$${_formatearMoneda(_resumenFinanciero['totalVentas'])}',
                    '$_cantidadVentas transacciones',
                    Icons.point_of_sale,
                    Colors.green,
                  ),
                  const SizedBox(height: 12),

                  // GASTOS
                  _buildResumenCardGeneral(
                    'GASTOS',
                    '\$${_formatearMoneda(_resumenFinanciero['totalGastos'])}',
                    'Gastos operativos',
                    Icons.remove_circle,
                    Colors.red,
                  ),
                  const SizedBox(height: 12),

                  // UTILIDAD BRUTA (Ventas - Compras)
                  _buildResumenCardGeneral(
                    'UTILIDAD BRUTA',
                    '\$${_formatearMoneda(utilidadBruta)}',
                    'Ventas - Compras',
                    Icons.trending_up,
                    utilidadBruta >= 0 ? Colors.blue : Colors.red,
                  ),
                  const SizedBox(height: 12),

                  // UTILIDAD NETA (Lo que realmente generó)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: utilidadNeta >= 0
                            ? [Colors.green[700]!, Colors.green[500]!]
                            : [Colors.red[700]!, Colors.red[500]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: (utilidadNeta >= 0 ? Colors.green : Colors.red).withAlpha(77),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'GENERADO (NETO)',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '\$${_formatearMoneda(utilidadNeta)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ventas - Compras - Gastos',
                          style: TextStyle(
                            color: Colors.white.withAlpha(204),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Resumen detallado
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DETALLE DEL PERÍODO',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetalleFila('Ventas Totales:', _resumenFinanciero['totalVentas'], Colors.green),
                  _buildDetalleFila('Compras Totales:', -_resumenFinanciero['totalCompras'], Colors.orange),
                  _buildDetalleFila('Gastos:', -_resumenFinanciero['totalGastos'], Colors.red),
                  const Divider(height: 24),
                  _buildDetalleFila('Utilidad Bruta:', utilidadBruta, utilidadBruta >= 0 ? Colors.blue : Colors.red, isBold: true),
                  _buildDetalleFila('Generado (Neto):', utilidadNeta, utilidadNeta >= 0 ? Colors.green[700]! : Colors.red[700]!, isBold: true),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _buildResumenCardGeneral(String titulo, String monto, String subtitulo, IconData icono, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(77), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(26),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  monto,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetalleFila(String label, double valor, Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: Colors.grey[700],
            ),
          ),
          Text(
            '${valor >= 0 ? '+' : ''}\$${_formatearMoneda(valor)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // Resto del código permanece igual...
  
  Future<void> _mostrarDetalleVenta(Map<String, dynamic> venta) async {
    final detalles = venta['productos'] as List<Map<String, dynamic>>;
    final empleadoNombre = venta['empleado'];

    if (!mounted) return;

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
                            'Venta #${venta['id']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            empleadoNombre,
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
                Row(
                  children: [
                    Expanded(
                      child: _buildResumenItem(
                        'Total Ventas',
                        '\$${_formatearMoneda(venta['totalVentas'])}',
                        Colors.blue,
                      ),
                    ),
                    Expanded(
                      child: _buildResumenItem(
                        'Gastos',
                        '\$${_formatearMoneda(venta['gastos'])}',
                        Colors.orange,
                      ),
                    ),
                    Expanded(
                      child: _buildResumenItem(
                        'Salario',
                        '\$${_formatearMoneda(venta['salario'])}',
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
                        '\$${_formatearMoneda(venta['totalNeto'])}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Detalle de Productos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: detalles.isEmpty
                      ? const Center(child: Text('No hay detalles'))
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: detalles.length,
                          itemBuilder: (context, index) {
                            final detalle = detalles[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.blue[100],
                                child: Text('${index + 1}'),
                              ),
                              title: Text(detalle['nombre']),
                              subtitle: Text(
                                'Cantidad: ${detalle['cantidad']}',
                              ),
                              trailing: Text(
                                '\$${_formatearMoneda(detalle['precio'] * detalle['cantidad'])}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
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
      ),
    );
  }

  // WIDGETS PARA REPORTE DIARIO
  Widget _buildReporteDiarioTab() {
    final totalVentas = _ventasDelDia.fold(0.0, (sum, v) => sum + v['totalVentas']);
    final totalGastos = _ventasDelDia.fold(0.0, (sum, v) => sum + v['gastos']);
    final totalSalarios = _ventasDelDia.fold(0.0, (sum, v) => sum + v['salario']);
    final totalNeto = _ventasDelDia.fold(0.0, (sum, v) => sum + v['totalNeto']);

    final fechaFormateada = DateFormat('EEEE, d MMMM yyyy').format(_fechaSeleccionada);

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.purple[700],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      fechaFormateada,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _seleccionarFecha,
                    icon: const Icon(Icons.edit_calendar, color: Colors.white, size: 16),
                    label: const Text(
                      'Cambiar',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple[700]!, Colors.purple[500]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withAlpha(77),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'RESUMEN DEL DÍA',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildResumenCard(
                          'Ventas',
                          '\$${_formatearMoneda(totalVentas)}',
                          Icons.trending_up,
                          Colors.white,
                        ),
                      ),
                      Expanded(
                        child: _buildResumenCard(
                          'Transacc.',
                          '${_ventasDelDia.length}',
                          Icons.receipt,
                          Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildResumenCard(
                          'Gastos',
                          '\$${_formatearMoneda(totalGastos)}',
                          Icons.remove_circle,
                          Colors.orange[100]!,
                        ),
                      ),
                      Expanded(
                        child: _buildResumenCard(
                          'Salarios',
                          '\$${_formatearMoneda(totalSalarios)}',
                          Icons.person,
                          Colors.blue[100]!,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: totalNeto >= 0 ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'TOTAL NETO: ',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '\$${_formatearMoneda(totalNeto)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Transacciones del Día',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _cargarDatos,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Actualizar', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),

          _ventasDelDia.isEmpty
              ? const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No hay ventas este día',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final venta = _ventasDelDia[index];
                      final empleado = venta['empleado'];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: venta['totalNeto'] >= 0
                                ? Colors.green[100]
                                : Colors.red[100],
                            child: Icon(
                              Icons.point_of_sale,
                              color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                              size: 20,
                            ),
                          ),
                          title: Text('Venta #${venta['id']} - $empleado'),
                          subtitle: Text(
                            'Ventas: \$${_formatearMoneda(venta['totalVentas'])} | Gastos: \$${_formatearMoneda(venta['gastos'])}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            '\$${_formatearMoneda(venta['totalNeto'])}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: venta['totalNeto'] >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                          onTap: () => _mostrarDetalleVenta(venta),
                        ),
                      );
                    },
                    childCount: _ventasDelDia.length,
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildResumenCard(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: color.withAlpha(179),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // ANÁLISIS FINANCIERO
  Widget _buildAnalisisFinancieroTab() {
    final totalVentas = (_resumenFinanciero['totalVentas'] ?? 0.0) as double;
    final totalGastos = (_resumenFinanciero['totalGastos'] ?? 0.0) as double;
    final totalSalarios = (_resumenFinanciero['totalSalarios'] ?? 0.0) as double;
    final totalNeto = (_resumenFinanciero['totalNeto'] ?? 0.0) as double;
    final totalTransacciones = (_resumenFinanciero['totalTransacciones'] ?? 0) as int;
    final promedioVenta = (_resumenFinanciero['promedioVenta'] ?? 0.0) as double;

    final totalAnterior = (_resumenPeriodoAnterior?['totalVentas'] ?? 0.0) as double;
    final variacionVentas = totalAnterior > 0
        ? ((totalVentas - totalAnterior) / totalAnterior) * 100
        : 0.0;

    final inicio = DateFormat('dd/MM/yy').format(_fechaSeleccionada);
    final fin = DateFormat('dd/MM/yy').format(DateTime.now());
    final tituloPeriodo = '$inicio - $fin';

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.blue[800],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tituloPeriodo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _seleccionarRango,
                    icon: const Icon(Icons.filter_list, color: Colors.white, size: 16),
                    label: const Text(
                      'Filtrar',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue[800]!, Colors.blue[600]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withAlpha(77),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Text(
                            '\$${_formatearMoneda(totalVentas)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (_comparandoPeriodos && variacionVentas != 0) ...[
                        const SizedBox(width: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: variacionVentas >= 0 ? Colors.green : Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                variacionVentas >= 0
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${variacionVentas.abs().toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'TOTAL VENTAS',
                    style: TextStyle(
                      color: Colors.white.withAlpha(179),
                      fontSize: 11,
                    ),
                  ),
                  const Divider(color: Colors.white24, height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildResumenCard(
                          'Transacciones',
                          '$totalTransacciones',
                          Icons.receipt,
                          Colors.white,
                        ),
                      ),
                      Expanded(
                        child: _buildResumenCard(
                          'Promedio',
                          '\$${_formatearMoneda(promedioVenta)}',
                          Icons.show_chart,
                          Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _buildMetricaFinanciera(
                    'Total Ventas',
                    totalVentas,
                    Colors.green,
                    Icons.trending_up,
                  ),
                  _buildMetricaFinanciera(
                    'Gastos Operativos',
                    totalGastos,
                    Colors.orange,
                    Icons.remove_circle,
                  ),
                  _buildMetricaFinanciera(
                    'Salarios',
                    totalSalarios,
                    Colors.purple,
                    Icons.people,
                  ),
                  const Divider(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: totalNeto >= 0 ? Colors.green[50] : Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'UTILIDAD NETA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '\$${_formatearMoneda(totalNeto)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: totalNeto >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricaFinanciera(String label, double valor, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Text(
            '\$${_formatearMoneda(valor)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // RENDIMIENTO
  Widget _buildRendimientoTab() {
    final tituloRango = _rangoRendimiento != null
        ? '${DateFormat('dd/MM').format(_rangoRendimiento!.start)} - ${DateFormat('dd/MM').format(_rangoRendimiento!.end)}'
        : 'Últimos 30 días';

    return RefreshIndicator(
      onRefresh: _cargarRendimiento,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.green[800],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tituloRango,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _seleccionarRangoRendimiento,
                    icon: const Icon(Icons.filter_list, color: Colors.white, size: 16),
                    label: const Text(
                      'Filtrar',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Productos Más Vendidos',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._productosTop.asMap().entries.map((entry) {
                    final index = entry.key;
                    final producto = entry.value;
                    final esTop3 = index < 3;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: esTop3
                              ? Colors.amber[100]
                              : Colors.grey[200],
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: esTop3 ? Colors.amber[800] : Colors.grey[600],
                              fontWeight: esTop3 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                        title: Text(producto['nombre']),
                        subtitle: Text(
                          '${producto['cantidad_vendida']} unidades vendidas',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          '\$${_formatearMoneda(producto['total_ventas'])}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Empleados Destacados',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._empleadosTop.asMap().entries.map((entry) {
                    final index = entry.key;
                    final empleado = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue[100],
                          child: Text('${index + 1}'),
                        ),
                        title: Text(empleado['nombre']),
                        subtitle: Text(
                          '${empleado['cantidad_ventas']} ventas',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\$${_formatearMoneda(empleado['total_ventas'])}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                            Text(
                              'Neto: \$${_formatearMoneda(empleado['total_netos'])}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes y Análisis'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Resumen General'),
            Tab(text: 'Reporte Diario'),
            Tab(text: 'Análisis Financiero'),
            Tab(text: 'Rendimiento'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildResumenGeneralTab(),
                _buildReporteDiarioTab(),
                _buildAnalisisFinancieroTab(),
                _buildRendimientoTab(),
              ],
            ),
    );
  }
}
