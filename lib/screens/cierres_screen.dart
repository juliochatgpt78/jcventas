import 'package:flutter/material.dart';

class CierresScreen extends StatefulWidget {
  const CierresScreen({super.key});

  @override
  State<CierresScreen> createState() => _CierresScreenState();
}

class _CierresScreenState extends State<CierresScreen> {
  // Lista de cierres diarios
  final List<Map<String, dynamic>> cierresDiarios = [];

  String filtroPeriodo = 'Todos';
  String busqueda = '';

  List<Map<String, dynamic>> get cierresFiltrados {
    var cierres = cierresDiarios;

    // Filtro por período
    if (filtroPeriodo == 'Últimos 7 días') {
      // Simulación: tomar los primeros 7 cierres
      cierres = cierres.take(7).toList();
    } else if (filtroPeriodo == 'Este mes') {
      cierres = cierres.where((c) => c['fecha'].toString().contains('/02/')).toList();
    }

    // Filtro por búsqueda
    if (busqueda.isNotEmpty) {
      cierres = cierres.where((c) {
        return c['id'].toString().toLowerCase().contains(busqueda.toLowerCase()) ||
               c['fecha'].toString().contains(busqueda) ||
               (c['notas'] as String).toLowerCase().contains(busqueda.toLowerCase());
      }).toList();
    }

    return cierres;
  }

  // Calcular totales
  double get totalVentasPeriodo {
    return cierresFiltrados.fold(0.0, (sum, c) => sum + (c['totalVentas'] as double));
  }

  double get totalGananciasPeriodo {
    return cierresFiltrados.fold(0.0, (sum, c) => sum + (c['gananciaNeta'] as double));
  }

  int get totalUnidadesPeriodo {
    return cierresFiltrados.fold(0, (sum, c) => sum + (c['unidadesVendidas'] as int));
  }

  double get promedioVentasDiarias {
    if (cierresFiltrados.isEmpty) return 0;
    return totalVentasPeriodo / cierresFiltrados.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Resumen superior
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.green[50],
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildResumenCard(
                        'Total Ventas',
                        '\$${totalVentasPeriodo.toStringAsFixed(2)}',
                        Icons.attach_money,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildResumenCard(
                        'Ganancia Neta',
                        '\$${totalGananciasPeriodo.toStringAsFixed(2)}',
                        Icons.trending_up,
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildResumenCard(
                        'Unidades Vendidas',
                        totalUnidadesPeriodo.toString(),
                        Icons.shopping_bag,
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildResumenCard(
                        'Promedio Diario',
                        '\$${promedioVentasDiarias.toStringAsFixed(2)}',
                        Icons.calendar_today,
                        Colors.purple,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Filtros y búsqueda
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                // Barra de búsqueda
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar por ID, fecha o notas...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onChanged: (value) {
                    setState(() {
                      busqueda = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                // Filtros de período
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFiltroChip('Todos'),
                      const SizedBox(width: 8),
                      _buildFiltroChip('Últimos 7 días'),
                      const SizedBox(width: 8),
                      _buildFiltroChip('Este mes'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Lista de cierres
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cierresFiltrados.length,
              itemBuilder: (context, index) {
                final cierre = cierresFiltrados[index];
                return _buildCierreCard(cierre);
              },
            ),
          ),
        ],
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
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icono, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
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
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltroChip(String periodo) {
    final seleccionado = filtroPeriodo == periodo;
    return ChoiceChip(
      label: Text(periodo),
      selected: seleccionado,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            filtroPeriodo = periodo;
          });
        }
      },
      selectedColor: Colors.green[100],
      labelStyle: TextStyle(
        color: seleccionado ? Colors.green[700] : Colors.grey[700],
        fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildCierreCard(Map<String, dynamic> cierre) {
    final colorEstado = Colors.green;
    final cantidadProductos = (cierre['productos'] as List).length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _mostrarDetalleCierre(cierre),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header con ID, fecha y estado
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.receipt_long, color: Colors.green[700], size: 20),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cierre['id'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 12, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                cierre['fecha'],
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                cierre['horaCierre'],
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cierre['estado'],
                      style: TextStyle(
                        color: colorEstado,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              // Métricas del cierre
              Row(
                children: [
                  Expanded(
                    child: _buildMetricaCierre(
                      Icons.shopping_bag,
                      'Unidades',
                      '${cierre['unidadesVendidas']}',
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildMetricaCierre(
                      Icons.attach_money,
                      'Ventas',
                      '\$${cierre['totalVentas'].toStringAsFixed(2)}',
                      Colors.green,
                    ),
                  ),
                  Expanded(
                    child: _buildMetricaCierre(
                      Icons.trending_up,
                      'Ganancia',
                      '\$${cierre['gananciaNeta'].toStringAsFixed(2)}',
                      Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Info adicional
              Row(
                children: [
                  Icon(Icons.inventory_2, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Text(
                    '$cantidadProductos productos diferentes',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
                ],
              ),
              // Notas si existen
              if ((cierre['notas'] as String).isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.note, size: 16, color: Colors.amber[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cierre['notas'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber[800],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricaCierre(IconData icono, String etiqueta, String valor, Color color) {
    return Column(
      children: [
        Icon(icono, size: 20, color: color),
        const SizedBox(height: 4),
        Text(
          etiqueta,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
        Text(
          valor,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  void _mostrarDetalleCierre(Map<String, dynamic> cierre) {
    final productos = cierre['productos'] as List;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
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
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cierre['id'],
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 6),
                            Text(
                              '${cierre['fecha']} • ${cierre['horaCierre']}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        cierre['estado'],
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Resumen de totales
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildDetalleMetrica('Unidades', '${cierre['unidadesVendidas']}', Icons.shopping_bag, Colors.orange),
                      _buildDetalleMetrica('Ventas', '\$${cierre['totalVentas'].toStringAsFixed(2)}', Icons.attach_money, Colors.green),
                      _buildDetalleMetrica('Gastos', '-\$${cierre['gastos'].toStringAsFixed(2)}', Icons.money_off, Colors.red),
                      _buildDetalleMetrica('Neto', '\$${cierre['gananciaNeta'].toStringAsFixed(2)}', Icons.trending_up, Colors.blue),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Lista de productos
                Row(
                  children: [
                    Icon(Icons.inventory_2, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Text(
                      'Productos Vendidos (${productos.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: productos.length,
                    itemBuilder: (context, index) {
                      final producto = productos[index];
                      return _buildProductoVendidoCard(producto, index);
                    },
                  ),
                ),
                const Divider(height: 32),
                // Botón de cerrar
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    label: const Text('Cerrar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetalleMetrica(String etiqueta, String valor, IconData icono, Color color) {
    return Column(
      children: [
        Icon(icono, size: 28, color: color),
        const SizedBox(height: 6),
        Text(
          etiqueta,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        Text(
          valor,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildProductoVendidoCard(Map<String, dynamic> producto, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.grey[50],
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: Text(
            '${index + 1}',
            style: TextStyle(
              color: Colors.blue[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          producto['nombre'],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${producto['cantidad']} x \$${producto['precio'].toStringAsFixed(2)}',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 13,
          ),
        ),
        trailing: Text(
          '\$${producto['subtotal'].toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.green[700],
          ),
        ),
      ),
    );
  }
}
