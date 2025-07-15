import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/dashboard_providers.dart';
import '../../../domain/entities/daily_mood_stats.dart';
import '../../../domain/entities/mood_percentage.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {


  @override
  void initState() {
    super.initState();
    // Forzamos la carga de los datos al iniciar la pantalla
    Future.microtask(() async {
      // Cargamos todos los datos necesarios
      await ref.read(refreshTopMoodProvider)();
      // Esperamos a que se carguen los datos de porcentajes de emociones y estadísticas de usuarios
      await Future.wait([
        ref.read(todayMoodPercentageProvider.future),
        ref.read(todayUserStatsProvider.future),
      ]);
    });
  }
  
  @override
  Widget build(BuildContext context) {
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
                      'Dashboard',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    
                    // KPI Cards
                    _buildKpiCards(context),
                    const SizedBox(height: 24),
                    
                    // Mood trend chart
                    _buildMoodTrendChart(context),
                    const SizedBox(height: 24),
                    
                    // Mood distribution
                    _buildMoodDistribution(context),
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
                  isSelected: true,
                  onTap: () {},
                ),
                _buildNavItem(
                  context, 
                  'Análisis de Estados de Ánimo', 
                  Icons.analytics_rounded,
                  onTap: () {
                    // Navegar a la pantalla de análisis de estados de ánimo
                    context.go('/mood-analysis');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Trabajadores', 
                  Icons.people_alt_rounded,
                  onTap: () {
                    // Navegar a la pantalla de gestión de trabajadores
                    context.go('/worker-management');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Tablón de Anuncios', 
                  Icons.announcement_rounded,
                  onTap: () {
                    // Navegar a la pantalla de tablón de anuncios
                    context.go('/announcements');
                  },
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
          ? colorScheme.primaryContainer.withOpacity(0.2) 
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: colorScheme.primaryContainer.withOpacity(0.1),
        splashColor: colorScheme.primaryContainer.withOpacity(0.1),
        highlightColor: colorScheme.primaryContainer.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon, 
                color: colorScheme.onPrimary.withOpacity(isSelected ? 1 : 0.7),
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.openSans(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: colorScheme.onPrimary.withOpacity(isSelected ? 1 : 0.7),
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildKpiCards(BuildContext context) {
    final topMoodAsync = ref.watch(todayTopMoodProvider);
    
    return Row(
      children: [
        Expanded(
          child: topMoodAsync.when(
            data: (emotionStats) {
              // Verificar si hay datos disponibles para hoy
              if (emotionStats == null) {
                return _buildKpiCard(
                  context,
                  'Ánimo Promedio Hoy',
                  'No hay datos para hoy',
                  Icons.sentiment_neutral_rounded,
                  Colors.grey,
                );
              }
              
              // Determine the appropriate icon color based on the mood
              Color iconColor;
              switch(emotionStats.mood.toLowerCase()) {
                case 'feliz':
                  iconColor = Colors.yellow;
                  break;
                case 'motivado':
                  iconColor = Colors.green;
                  break;
                case 'tranquilo':
                  iconColor = Colors.blue;
                  break;
                case 'estresado':
                  iconColor = Colors.orange;
                  break;
                case 'enojado':
                  iconColor = Colors.red;
                  break;
                default:
                  iconColor = Colors.green;
              }
              
              return _buildKpiCard(
                context,
                'Ánimo Promedio Hoy',
                emotionStats.mood,
                Icons.sentiment_satisfied_alt_rounded,
                iconColor,
              );
            },
            loading: () => _buildKpiCard(
              context,
              'Ánimo Promedio Hoy',
              'Cargando...',
              Icons.sentiment_satisfied_alt_rounded,
              Colors.grey,
            ),
            error: (error, stackTrace) => _buildKpiCard(
              context,
              'Ánimo Promedio Hoy',
              'Error al cargar',
              Icons.error_outline,
              Colors.red,
            ),
          ),
        ),  
        const SizedBox(width: 16),
        Expanded(
          child: ref.watch(todayUserStatsProvider).when(
            data: (userStats) => _buildKpiCard(
              context,
              'Participación Hoy',
              '${userStats.usersPublishedToday}/${userStats.totalEmployees} Registros',
              Icons.how_to_vote_rounded,
              Colors.blue,
            ),
            loading: () => _buildKpiCard(
              context,
              'Participación Hoy',
              'Cargando...',
              Icons.how_to_vote_rounded,
              Colors.grey,
            ),
            error: (error, stackTrace) => _buildKpiCard(
              context,
              'Participación Hoy',
              'Error al cargar',
              Icons.error_outline,
              Colors.red,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ref.watch(todayUserStatsProvider).when(
            data: (userStats) => _buildKpiCard(
              context,
              'Usuarios Activos',
              '${userStats.totalEmployees}',
              Icons.people_alt_rounded,
              Colors.orange,
            ),
            loading: () => _buildKpiCard(
              context,
              'Usuarios Activos',
              'Cargando...',
              Icons.people_alt_rounded,
              Colors.grey,
            ),
            error: (error, stackTrace) => _buildKpiCard(
              context,
              'Usuarios Activos',
              'Error al cargar',
              Icons.error_outline,
              Colors.red,
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildKpiCard(
    BuildContext context, 
    String title, 
    String value, 
    IconData icon,
    Color iconColor,
  ) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: iconColor,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMoodTrendChart(BuildContext context) {
    final theme = Theme.of(context);
  
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tendencia del Ánimo Promedio (Últimos 30 Días)',
                  style: theme.textTheme.titleMedium,
                ),
                Consumer(
                  builder: (context, ref, child) {
                    final moodData = ref.watch(last30DaysMoodProvider);
                    return moodData.maybeWhen(
                      loading: () => const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      error: (_, __) => IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () => ref.read(refreshTopMoodProvider)(),
                        tooltip: 'Recargar datos',
                      ),
                      orElse: () => const SizedBox.shrink(),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: Consumer(
                builder: (context, ref, child) {
                  final moodData = ref.watch(last30DaysMoodProvider);
                  return moodData.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (error, stackTrace) => Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          Text('Error al cargar datos: ${error.toString().split('\n').first}'),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => ref.read(refreshTopMoodProvider)(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                    data: (data) => _buildLineChart(context, data),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLineChart(BuildContext context, List<DailyMoodStats> moodData) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Process the mood data to create FlSpots
    final List<FlSpot> spots = [];
    final Map<int, String> dateLabels = {};
    
    // Sort the data by date to ensure chronological order
    //moodData.sort((a, b) => DateTime.parse(a.date).compareTo(DateTime.parse(b.date)));
    
    // Process the data to create spots for the chart
    for (int i = 0; i < moodData.length; i++) {
      final item = moodData[i];
      // Ensure the date is valid before parsing
      if (item.date.isNotEmpty) {
        final date = DateTime.parse(item.date);
        //final dayOfMonth = date.day.toDouble();
        
        // Add the spot with the day of month as X and mood value as Y
        spots.add(FlSpot(i.toDouble(), item.mood));
        
        // Store date labels for specific days (start, middle, end)
        //if (i == 0 || i == moodData.length ~/ 2 || i == moodData.length - 1) {
          dateLabels[i] = '${date.day}/${date.month}';
        //}
      }
    }
    
    // If no data is available, show a default spot to avoid empty chart
    if (spots.isEmpty) {
      spots.add(const FlSpot(15, 3));
    }
    
    // Find min and max X values
    final double minX = spots.isNotEmpty ? spots.first.x : 1;
    final double maxX = spots.isNotEmpty ? spots.last.x : moodData.length.toDouble();
    
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.primary.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: colorScheme.onPrimary.withOpacity(0.2),
                strokeWidth: 1,
              );
            },
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  // Show date labels for specific days
                  final text = dateLabels[value.toInt()] ?? '';
                  
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      text,
                      style: GoogleFonts.openSans(
                        color: colorScheme.onPrimary.withOpacity(0.8),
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
                reservedSize: 80,
                getTitlesWidget: (value, meta) {
                  IconData? icon;
                  Color? color;
                  
                  switch (value.toInt()) {
                    case 5:
                      icon = Icons.sentiment_very_dissatisfied;
                      color = Colors.red;
                      break;
                    case 4:
                      icon = Icons.sentiment_dissatisfied;
                      color = Colors.orange;
                      break;
                    case 3:
                      icon = Icons.sentiment_neutral;
                      color = Colors.blue;
                      break;
                    case 2:
                      icon = Icons.sentiment_satisfied;
                      color = Colors.green;
                      break;
                    case 1:
                      icon = Icons.sentiment_very_satisfied;
                      color = Colors.yellow;
                      break;
                  }
                  
                  return icon != null ? Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Icon(
                      icon,
                      color: color,
                      size: 18,
                    ),
                  ) : const SizedBox.shrink();
                },
              ),
            ),
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: false,
              ),
            ),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: false,
              ),
            ),
          ),
          borderData: FlBorderData(
            show: false,
          ),
          minX: minX,
          maxX: maxX,
          minY: 1,
          maxY: 5,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: colorScheme.secondary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: false,
              ),
              belowBarData: BarAreaData(
                show: true,
                color: colorScheme.secondary.withOpacity(0.2),
                gradient: LinearGradient(
                  colors: [
                    colorScheme.secondary.withOpacity(0.5),
                    colorScheme.secondary.withOpacity(0.2),
                    colorScheme.secondary.withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMoodDistribution(BuildContext context) {
    final theme = Theme.of(context);
    
    // Colores para los estados de ánimo según especificaciones
    const happyColor = Colors.yellow; // Amarillo para feliz
    const motivatedColor = Colors.green; // Verde para motivado
    const calmColor = Colors.blue; // Azul para tranquilo
    const stressedColor = Colors.orange; // Naranja para estresado
    const angryColor = Colors.red; // Rojo para enojado
    
    // Mapa de colores para cada emoción
    final moodColorMap = {
      'Feliz': happyColor,
      'Motivado': motivatedColor,
      'Tranquilo': calmColor,
      'Estresado': stressedColor,
      'Enojado': angryColor,
    };
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distribución Actual de Estados de Ánimo',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: Consumer(builder: (context, ref, _) {
                final moodPercentageData = ref.watch(todayMoodPercentageProvider);
                
                return moodPercentageData.when(
                  data: (moodPercentages) {
                    return Row(
                      children: [
                        // Pie chart
                        Expanded(
                          flex: 2,
                          child: _buildPieChart(context, moodPercentages, moodColorMap),
                        ),
                        
                        // Legend
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: moodPercentages.map((moodData) {
                                final color = moodColorMap[moodData.mood] ?? Colors.grey;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                                  child: _buildLegendItem(
                                    context, 
                                    moodData.mood, 
                                    '${moodData.percentage}%', 
                                    color,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => Center(
                    child: Text(
                      'Error al cargar datos: ${error.toString()}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: const Text('Ver Reporte Detallado'),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Añadir Trabajador'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPieChart(
    BuildContext context, 
    List<MoodPercentage> moodPercentages,
    Map<String, Color> moodColorMap,
  ) {
    // Si no hay datos, mostrar un mensaje
    if (moodPercentages.isEmpty) {
      return const Center(
        child: Text('No hay datos disponibles'),
      );
    }
    
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: moodPercentages.map((moodData) {
          // Obtener el color para esta emoción, o gris si no se encuentra
          final color = moodColorMap[moodData.mood] ?? Colors.grey;
          
          return PieChartSectionData(
            value: moodData.percentage.toDouble(),
            color: color,
            radius: 80,
            showTitle: false,
          );
        }).toList(),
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
}
