import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/mood_analysis_providers.dart';

class MoodAnalysisScreen extends ConsumerStatefulWidget {
  const MoodAnalysisScreen({super.key});

  @override
  ConsumerState<MoodAnalysisScreen> createState() => _MoodAnalysisScreenState();
}

class _MoodAnalysisScreenState extends ConsumerState<MoodAnalysisScreen> {
  // Estado para los filtros
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  String _selectedMoodFilter = 'Todos';
  
  @override
  void initState() {
    super.initState();
    
    // Cargar datos al iniciar la vista
    Future.microtask(() {
      ref.read(moodAnalysisProvider.notifier).fetchDailyMoodStats(
        startDate: _selectedDateRange.start,
        endDate: _selectedDateRange.end,
        moodFilter: _selectedMoodFilter,
      );
      // Cargar datos paginados para la tabla detallada
      ref.read(moodAnalysisProvider.notifier).fetchDailyMoodFullStatsPaginated();
    });
  }
  
  // Opciones para filtros
  final List<String> _moodOptions = [
    'Todos',
    'Feliz',
    'Motivado',
    'Tranquilo',
    'Estresado',
    'Enojado',
  ];

  // Colores para los estados de ánimo según especificaciones
  final Color happyColor = Colors.yellow; // Amarillo para feliz
  final Color motivatedColor = Colors.green; // Verde para motivado
  final Color calmColor = Colors.blue; // Azul para tranquilo
  final Color stressedColor = Colors.orange; // Naranja para estresado
  final Color angryColor = Colors.red; // Rojo para enojado

@override
  Widget build(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    final theme = Theme.of(context);
    
    return Scaffold(
      body: Row(
        children: [
          // Sidebar navigation
          _buildSidebar(context),
          
          // Main content area
          Expanded(
            child: Container(
              color: theme.scaffoldBackgroundColor,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Análisis de Estados de Ánimo',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 24),
                      
                      // Panel de filtros (siempre visible)
                      _buildFilterPanel(context),
                      const SizedBox(height: 24),
                      
                      // Contenido condicional: Loader, Error o Gráficos
                      if (moodAnalysisState.isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 48.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (moodAnalysisState.errorMessage != null)
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
                              const SizedBox(height: 16),
                              Text('Error: ${moodAnalysisState.errorMessage}', style: theme.textTheme.titleMedium),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  ref.read(moodAnalysisProvider.notifier).fetchDailyMoodStats(
                                    startDate: _selectedDateRange.start,
                                    endDate: _selectedDateRange.end,
                                    moodFilter: _selectedMoodFilter,
                                  );
                                },
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        )
                      else
                        // Columna para los gráficos y la tabla para que se muestren juntos
                        Column(
                          children: [
                            _buildMoodTrendChart(context),
                            const SizedBox(height: 24),
                            _buildMoodDistributionChart(context),
                            const SizedBox(height: 24),
                            _buildDetailedDataTable(context),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSidebar(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Container(
      width: 280,
      color: colorScheme.primary,
      child: Column(
        children: [
          // App logo/title
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            alignment: Alignment.center,
            child: Text(
              'CanteraConnect',
              style: GoogleFonts.montserrat(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimary,
              ),
            ),
          ),
          
          const Divider(color: Colors.white24, height: 1),
          
          // Navigation items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildNavItem(
                  context, 
                  'Dashboard', 
                  Icons.dashboard_rounded,
                  onTap: () {
                    // Navegar al dashboard
                    context.go('/dashboard');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Análisis de Estados de Ánimo', 
                  Icons.analytics_rounded,
                  isSelected: true,
                  onTap: () {},
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Trabajadores', 
                  Icons.people_alt_rounded,
                  onTap: () {},
                ),
                _buildNavItem(
                  context, 
                  'Tablón de Anuncios', 
                  Icons.announcement_rounded,
                  onTap: () {},
                ),
                _buildNavItem(
                  context, 
                  'Configuración', 
                  Icons.settings_rounded,
                  onTap: () {},
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Administradores', 
                  Icons.admin_panel_settings_rounded,
                  onTap: () {
                    // Navegar a la pantalla de gestión de administradores
                    context.go('/admin-management');
                  },
                ),
              ],
            ),
          ),
          
          // User info and logout
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Divider(color: Colors.white24, height: 1),
                const SizedBox(height: 16),
                _buildNavItem(
                  context, 
                  'Cerrar Sesión', 
                  Icons.logout_rounded,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildNavItem(
    BuildContext context, 
    String title, 
    IconData icon, 
    {bool isSelected = false, 
    required VoidCallback onTap}
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Material(
      color: isSelected 
        ? colorScheme.primary.withOpacity(0.2) 
        : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16, 
            vertical: 12,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: colorScheme.onPrimary,
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.openSans(
                    fontSize: 16,
                    fontWeight: isSelected 
                      ? FontWeight.bold 
                      : FontWeight.normal,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildFilterPanel(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filtros',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rango de Fechas',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _selectDateRange(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: theme.colorScheme.outline,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${DateFormat('dd/MM/yyyy').format(_selectedDateRange.start)} - ${DateFormat('dd/MM/yyyy').format(_selectedDateRange.end)}',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Icon(
                                Icons.calendar_today,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estado de Ánimo',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedMoodFilter,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _moodOptions.map((String mood) {
                          return DropdownMenuItem<String>(
                            value: mood,
                            child: Text(mood),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedMoodFilter = value!;
                          });
                          
                          // Cargar datos con el nuevo filtro de estado de ánimo
                          ref.read(moodAnalysisProvider.notifier).fetchDailyMoodStats(
                            startDate: _selectedDateRange.start,
                            endDate: _selectedDateRange.end,
                            moodFilter: _selectedMoodFilter,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                /* Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedDateRange = DateTimeRange(
                                start: DateTime.now().subtract(const Duration(days: 30)),
                                end: DateTime.now(),
                              );
                              _selectedMoodFilter = 'Todos';
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Limpiar'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            // Aplicar filtros y actualizar datos
                          },
                          icon: const Icon(Icons.filter_list),
                          label: const Text('Aplicar Filtros'),
                        ),
                      ],
                    ),
                  ],
                ), */
              ],
            ),
            
            /* const SizedBox(height: 16),
            Row(
              children: [
                // Presets de fechas
                _buildDatePresetButton(context, 'Últimos 7 días', 7),
                const SizedBox(width: 8),
                _buildDatePresetButton(context, 'Últimos 30 días', 30),
                const SizedBox(width: 8),
                _buildDatePresetButton(context, 'Mes Pasado', -1),
                const SizedBox(width: 8),
                _buildDatePresetButton(context, 'Este Año', 0),
              ],
            ), */
          ],
        ),
      ),
    );
  }

  Widget _buildDatePresetButton(BuildContext context, String label, int days) {
    return InkWell(
      onTap: () {
        setState(() {
          final now = DateTime.now();
          if (days > 0) {
            // Para "Últimos X días"
            _selectedDateRange = DateTimeRange(
              start: now.subtract(Duration(days: days)),
              end: now,
            );
          } else if (days == -1) {
            // Para "Mes Pasado"
            final lastMonth = DateTime(now.year, now.month - 1, 1);
            final lastDayOfLastMonth = DateTime(now.year, now.month, 0);
            _selectedDateRange = DateTimeRange(
              start: lastMonth,
              end: lastDayOfLastMonth,
            );
          } else if (days == 0) {
            // Para "Este Año"
            _selectedDateRange = DateTimeRange(
              start: DateTime(now.year, 1, 1),
              end: now,
            );
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ),
    );
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: _selectedDateRange,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
      
      // Cargar datos con el nuevo rango de fechas
      ref.read(moodAnalysisProvider.notifier).fetchDailyMoodStats(
        startDate: _selectedDateRange.start,
        endDate: _selectedDateRange.end,
        moodFilter: _selectedMoodFilter,
      );
    }
  }
  
  Widget _buildMoodTrendChart(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    
    // Si no hay datos, mostrar un mensaje
    if (moodAnalysisState.dailyTopMoods == null || moodAnalysisState.dailyTopMoods!.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'No hay datos disponibles para el período seleccionado',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Evolución del Promedio de Ánimo',
                  style: theme.textTheme.titleLarge,
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.download),
                      tooltip: 'Exportar como Imagen',
                      onPressed: () {
                        // Exportar gráfico como imagen
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.table_chart),
                      tooltip: 'Exportar como CSV',
                      onPressed: () {
                        // Exportar datos como CSV
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: _buildLineChart(context),
            ),
            const SizedBox(height: 16),
            // Leyenda para el gráfico de línea
            Wrap(
              spacing: 24,
              children: [
                _buildChartLegendItem(context, 'Promedio General', Colors.blue),
                if (_selectedMoodFilter == 'Todos')
                  _buildChartLegendItem(context, 'Feliz', happyColor),
                if (_selectedMoodFilter == 'Todos')
                  _buildChartLegendItem(context, 'Motivado', motivatedColor),
                if (_selectedMoodFilter == 'Todos')
                  _buildChartLegendItem(context, 'Tranquilo', calmColor),
                if (_selectedMoodFilter == 'Todos')
                  _buildChartLegendItem(context, 'Estresado', stressedColor),
                if (_selectedMoodFilter == 'Todos')
                  _buildChartLegendItem(context, 'Enojado', angryColor),
                if (_selectedMoodFilter != 'Todos')
                  _buildChartLegendItem(
                    context, 
                    _selectedMoodFilter, 
                    _getMoodColor(_selectedMoodFilter),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLineChart(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    final dailyMoods = moodAnalysisState.dailyTopMoods;
    
    // Si no hay datos, devolver un contenedor vacío
    if (dailyMoods == null || dailyMoods.isEmpty) {
      return Container();
    }
    
    // Preparar datos para el gráfico
    final List<FlSpot> spots = [];
    final Map<int, String> dateLabels = {};
    final Map<int, String> dateLabelsComplete = {};
    
    // Mapear los valores de estado de ánimo a valores numéricos
    // Feliz: 5, Motivado: 4, Tranquilo: 3, Estresado: 2, Enojado: 1
    for (int i = 0; i < dailyMoods.length; i++) {
      spots.add(FlSpot(i.toDouble(), dailyMoods[i].mood));
     
     // Store date labels
      dateLabels[i] = '${DateTime.parse(dailyMoods[i].date).day}/${DateTime.parse(dailyMoods[i].date).month}';
      dateLabelsComplete[i] = '${DateTime.parse(dailyMoods[i].date).day}/${DateTime.parse(dailyMoods[i].date).month}/${DateTime.parse(dailyMoods[i].date).year}';

    }
    // Usar los datos reales en lugar de los datos de ejemplo
    if (spots.isEmpty) {
      // Si no hay datos reales, usar datos de ejemplo como fallback
      spots.addAll([
      const FlSpot(0, 3.5),
      const FlSpot(1, 3.7),
      const FlSpot(2, 3.8),
      const FlSpot(3, 3.6),
      const FlSpot(4, 3.9),
      const FlSpot(5, 4.0),
      const FlSpot(6, 3.8),
      const FlSpot(7, 3.7),
      const FlSpot(8, 3.5),
      const FlSpot(9, 3.6),
      const FlSpot(10, 3.8),
      const FlSpot(11, 4.1),
      const FlSpot(12, 4.2),
      const FlSpot(13, 4.0),
      const FlSpot(14, 3.9),
    ]);
    }
    
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 1,
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey.withOpacity(0.3),
              strokeWidth: 1,
            );
          },
          getDrawingVerticalLine: (value) {
            return FlLine(
              color: Colors.grey.withOpacity(0.3),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 2,
              getTitlesWidget: (value, meta) {
                // Formato de fecha para el eje X
                final text = dateLabels[value.toInt()] ?? '';
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 8.0,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                String text = '';
                switch (value.toInt()) {
                  case 1:
                    text = 'Feliz';
                    break;
                  case 2:
                    text = 'Motivado';
                    break;
                  case 3:
                    text = 'Tranquilo';
                    break;
                  case 4:
                    text = 'Estresado';
                    break;
                  case 5:
                    text = 'Enojado';
                    break;
                }
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 8.0,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                );
              },
              reservedSize: 80,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        minX: 0,
        maxX: spots.isNotEmpty? spots.last.x : 14,
        minY: 1,
        maxY: 5,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.blue.withOpacity(0.2),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: Colors.blueGrey.withOpacity(0.8),
            getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
              return touchedBarSpots.map((barSpot) {
                final text = dateLabelsComplete[barSpot.x.toInt()] ?? '';
                return LineTooltipItem(
                  '$text\n',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: 'Valor: ${barSpot.y.toStringAsFixed(1)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }
  
  Widget _buildChartLegendItem(BuildContext context, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
  
  Widget _buildMoodDistributionChart(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    
    // Si no hay datos, mostrar un mensaje
    if (moodAnalysisState.moodPercentages == null || moodAnalysisState.moodPercentages!.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'No hay datos de distribución disponibles para el período seleccionado',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Distribución de Estados de Ánimo',
                  style: theme.textTheme.titleLarge,
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.download),
                      tooltip: 'Exportar como Imagen',
                      onPressed: () {
                        // Exportar gráfico como imagen
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.table_chart),
                      tooltip: 'Exportar como CSV',
                      onPressed: () {
                        // Exportar datos como CSV
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: Row(
                children: [
                  // Gráfico de pastel
                  Expanded(
                    flex: 2,
                    child: _buildPieChart(context),
                  ),
                  
                  // Leyenda (CORREGIDO: AHORA USA UN COLUMN)
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center, // Centra los items verticalmente
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: moodAnalysisState.moodPercentages!
                            .map((item) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4.0), // Añade espacio vertical
                                  child: _buildLegendItem(
                                    context,
                                    item.mood,
                                    '${item.percentage.toStringAsFixed(1)}%',
                                    _getMoodColor(item.mood),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPieChart(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    final moodPercentages = moodAnalysisState.moodPercentages;
    
    // Si no hay datos, devolver un contenedor vacío
    if (moodPercentages == null || moodPercentages.isEmpty) {
      return Container();
    }
    
    // Usar datos reales del API
    final List<PieChartSectionData> sections = [];
    for (final moodPercentage in moodPercentages) {
      sections.add(
        PieChartSectionData(
          color: _getMoodColor(moodPercentage.mood),
          value: moodPercentage.percentage.toDouble(),
          title: '',
          radius: 80,
          titleStyle: const TextStyle(fontSize: 0),
        ),
      );
    }
    
    // Si no hay secciones (por alguna razón), agregar una sección vacía
    if (sections.isEmpty) {
      sections.add(
        PieChartSectionData(
          color: Colors.grey,
          value: 100,
          title: '',
          radius: 80,
          titleStyle: const TextStyle(fontSize: 0),
        ),
      );
    }
    
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: sections,
      ),
    );
  }
  
  Widget _buildLegendItem(
    BuildContext context, 
    String title, 
    String percentage, 
    Color color,
  ) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: theme.textTheme.bodyLarge,
        ),
        const Spacer(),
        Text(
          percentage,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
  
  Widget _buildDetailedDataTable(BuildContext context) {
    final moodAnalysisState = ref.watch(moodAnalysisProvider);
    final theme = Theme.of(context);
    
    // Mostrar indicador de carga si está cargando
    if (moodAnalysisState.isLoadingFullStats) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Padding(
          padding: EdgeInsets.all(32.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Cargando datos detallados...'),
              ],
            ),
          ),
        ),
      );
    }
    
    // Mostrar error si hay algún error
    if (moodAnalysisState.fullStatsErrorMessage != null) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error al cargar datos detallados',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  moodAnalysisState.fullStatsErrorMessage!,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.read(moodAnalysisProvider.notifier).fetchDailyMoodFullStatsPaginated();
                  },
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    // Si no hay datos, mostrar un mensaje
    if (moodAnalysisState.dailyMoodFullStats == null || moodAnalysisState.dailyMoodFullStats!.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'No hay datos detallados disponibles para el período seleccionado',
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
        ),
      );
    }
    
    // Usar los datos paginados del API
    final dailyMoodFullStats = moodAnalysisState.dailyMoodFullStats!;
    
    // Preparar datos para la tabla usando los datos del API paginado
    final List<Map<String, dynamic>> tableData = [];
    
    for (final dayData in dailyMoodFullStats) {
      // Parsear la fecha
      final dateString = dayData['date'] as String;
      DateTime? date;
      try {
        date = DateTime.parse(dateString);
      } catch (e) {
        // Si no se puede parsear la fecha, usar la fecha actual
        date = DateTime.now();
      }
      
      final totalEmotions = dayData['totalEmotions'] as int;
      final topMood = dayData['topMood'] as String;
      final moods = dayData['moods'] as List<dynamic>;
      
      // Crear mapa de porcentajes para cada emoción
      final Map<String, double> percentages = {
        'Feliz': 0.0,
        'Motivado': 0.0,
        'Tranquilo': 0.0,
        'Estresado': 0.0,
        'Enojado': 0.0,
      };
      
      // Llenar los porcentajes con los datos del API
      for (final mood in moods) {
        final moodMap = mood as Map<String, dynamic>;
        final moodName = moodMap['mood'] as String;
        final percentage = (moodMap['percentage'] as int).toDouble();
        
        if (percentages.containsKey(moodName)) {
          percentages[moodName] = percentage;
        }
      }
      
      // Calcular el promedio ponderado (escala invertida según el cambio del usuario)
      double promedio = 0.0;
      
      promedio += percentages['Feliz']! * 1.0;
      promedio += percentages['Motivado']! * 2.0;
      promedio += percentages['Tranquilo']! * 3.0;
      promedio += percentages['Estresado']! * 4.0;
      promedio += percentages['Enojado']! * 5.0;
      
      // Normalizar el promedio a una escala de 1-5
      if (percentages.values.fold(0.0, (prev, e) => prev + e) > 0) {
        promedio = promedio / 100;
      }
      
      tableData.add({
        'fecha': date,
        'promedio': promedio,
        'respuestas': totalEmotions,
        'topMood': topMood,
        'feliz': percentages['Feliz']!,
        'motivado': percentages['Motivado']!,
        'tranquilo': percentages['Tranquilo']!,
        'estresado': percentages['Estresado']!,
        'enojado': percentages['Enojado']!,
      });
    }
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Datos Detallados',
                  style: theme.textTheme.titleLarge,
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    // Exportar datos como CSV
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Exportar como CSV'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: tableData.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'No hay datos para mostrar en la tabla',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  )
                : DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      theme.colorScheme.surfaceContainer,
                    ),
                    columns: const [
                      DataColumn(label: Text('Fecha')),
                      DataColumn(label: Text('Promedio')),
                      DataColumn(label: Text('Respuestas')),
                      DataColumn(label: Text('Feliz %')),
                      DataColumn(label: Text('Motivado %')),
                      DataColumn(label: Text('Tranquilo %')),
                      DataColumn(label: Text('Estresado %')),
                      DataColumn(label: Text('Enojado %')),
                    ],
                    rows: tableData.map((data) {
                      return DataRow(
                        cells: [
                          DataCell(Text(DateFormat('dd/MM/yyyy').format(data['fecha']))),
                          DataCell(Text(data['promedio'].toStringAsFixed(1))),
                          DataCell(Text(data['respuestas'].toString())),
                          DataCell(Text('${data['feliz'].toStringAsFixed(1)}%')),
                          DataCell(Text('${data['motivado'].toStringAsFixed(1)}%')),
                          DataCell(Text('${data['tranquilo'].toStringAsFixed(1)}%')),
                          DataCell(Text('${data['estresado'].toStringAsFixed(1)}%')),
                          DataCell(Text('${data['enojado'].toStringAsFixed(1)}%')),
                        ],
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            /* Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    // Página anterior
                  },
                ),
                const SizedBox(width: 16),
                Text('Página 1 de 3', style: theme.textTheme.bodyMedium),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () {
                    // Página siguiente
                  },
                ),
              ],
            ), */
          ],
        ),
      ),
    );
  }
  
  Color _getMoodColor(String mood) {
    switch (mood) {
      case 'Feliz':
        return happyColor;
      case 'Motivado':
        return motivatedColor;
      case 'Tranquilo':
        return calmColor;
      case 'Estresado':
        return stressedColor;
      case 'Enojado':
        return angryColor;
      default:
        return Colors.grey;
    }
  }
}
