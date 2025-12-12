import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../providers/vacation_request_provider.dart';
import '../../../domain/entities/vacation_request.dart';
import '../../widgets/sidebar_widget.dart';
import 'rejected_vacation_card.dart';

class VacationRequestScreen extends ConsumerStatefulWidget {
  const VacationRequestScreen({super.key});

  @override
  ConsumerState<VacationRequestScreen> createState() => _VacationRequestScreenState();
}

class _VacationRequestScreenState extends ConsumerState<VacationRequestScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  String _calendarFilter = 'all'; // 'all', 'accepted', 'rejected', 'pending'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: 0);
    _selectedDay = _focusedDay;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vacationRequestsAsync = ref.watch(vacationRequestsNotifierProvider);

    return Scaffold(
      body: Row(
        children: [
          // Sidebar navigation
          const SidebarWidget(currentRoute: '/vacation-requests'),
          
          // Main content area
          Expanded(
            child: Container(
              color: Colors.grey[50],
              child: Column(
                children: [
                  // Custom AppBar with Tabs
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Title and actions
                        Container(
                          height: 64,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Text(
                                'Gestión de Vacaciones',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 20,
                                  color: Colors.grey[800],
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () {
                                  // Actualizar según la pestaña activa
                                  if (_tabController.index == 0) {
                                    // Pestaña Calendario
                                    ref.read(allVacationRequestsNotifierProvider.notifier).refresh();
                                  } else if (_tabController.index == 1) {
                                    // Pestaña Autorizadas
                                    ref.read(acceptedVacationRequestsNotifierProvider.notifier).refresh();
                                  } else if (_tabController.index == 2) {
                                    // Pestaña Por Autorizar
                                    ref.read(vacationRequestsNotifierProvider.notifier).refresh();
                                  } else if (_tabController.index == 3) {
                                    // Pestaña No Autorizadas
                                    ref.read(rejectedVacationRequestsNotifierProvider.notifier).refresh();
                                  }
                                },
                                icon: const Icon(Icons.refresh_rounded),
                                tooltip: 'Actualizar',
                              ),
                            ],
                          ),
                        ),
                        // TabBar
                        TabBar(
                          controller: _tabController,
                          labelColor: Theme.of(context).primaryColor,
                          unselectedLabelColor: Colors.grey[600],
                          indicatorColor: Theme.of(context).primaryColor,
                          indicatorWeight: 3,
                          labelStyle: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          tabs: const [
                            Tab(
                              icon: Icon(Icons.calendar_month_rounded),
                              text: 'Calendario',
                            ),
                            Tab(
                              icon: Icon(Icons.check_circle_rounded),
                              text: 'Autorizadas',
                            ),
                            Tab(
                              icon: Icon(Icons.pending_actions_rounded),
                              text: 'Por Autorizar',
                            ),
                            Tab(
                              icon: Icon(Icons.cancel_rounded),
                              text: 'No Autorizadas',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Main content with TabBarView
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // Tab 1: Calendario
                        _buildCalendarTab(),
                        
                        // Tab 2: Autorizadas
                        _buildAcceptedRequestsTab(),
                        
                        // Tab 3: Por Autorizar (contenido actual)
                        _buildPendingRequestsTab(vacationRequestsAsync),
                        
                        // Tab 4: No Autorizadas
                        _buildRejectedRequestsTab(),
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

  // Widget para la pestaña de calendario
  Widget _buildCalendarTab() {
    final allRequestsAsync = ref.watch(allVacationRequestsNotifierProvider);
    
    return allRequestsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Text('Error al cargar solicitudes: $error'),
      ),
      data: (allRequests) {
        // Organizar solicitudes por fecha
        final Map<DateTime, Map<String, int>> requestsByDate = {};
        
        for (var request in allRequests) {
          try {
            // Parsear las fechas de la solicitud como listado de días individuales
            // Formato: "DD/MM/YYYY, DD/MM/YYYY, DD/MM/YYYY, ..."
            final fechasParts = request.fechas.split(',');
            
            // Procesar cada fecha individual
            for (var fechaStr in fechasParts) {
              final date = _parseDate(fechaStr.trim());
              
              if (date != null) {
                final normalizedDate = DateTime(date.year, date.month, date.day);
                
                if (!requestsByDate.containsKey(normalizedDate)) {
                  requestsByDate[normalizedDate] = {
                    'aceptada': 0,
                    'rechazada': 0,
                    'pendiente': 0,
                  };
                }
                
                final estado = request.estado ?? 'pendiente';
                requestsByDate[normalizedDate]![estado] = 
                    (requestsByDate[normalizedDate]![estado] ?? 0) + 1;
              }
            }
          } catch (e) {
            // Ignorar errores de parseo
          }
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Filtros
              Card(
                elevation: 2,
                shadowColor: Colors.grey.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildFilterButton('Todo', 'all'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildFilterButton('Autorizadas', 'aceptada'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildFilterButton('Por Autorizar', 'pendiente'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildFilterButton('No Autorizadas', 'rechazada'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Card con el calendario
              Card(
                elevation: 2,
                shadowColor: Colors.grey.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    locale: 'es_MX',
                    selectedDayPredicate: (day) {
                      return isSameDay(_selectedDay, day);
                    },
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onFormatChanged: (format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    // Builder personalizado para mostrar indicadores
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) {
                        return _buildDayCell(day, requestsByDate);
                      },
                      todayBuilder: (context, day, focusedDay) {
                        return _buildDayCell(day, requestsByDate, isToday: true);
                      },
                      selectedBuilder: (context, day, focusedDay) {
                        return _buildDayCell(day, requestsByDate, isSelected: true);
                      },
                    ),
                    // Estilos del calendario
                    calendarStyle: const CalendarStyle(
                      outsideDaysVisible: false,
                      cellMargin: EdgeInsets.all(2),
                      cellPadding: EdgeInsets.zero,
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                        fontSize: 14,
                      ),
                      weekendStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.red[400],
                        fontSize: 14,
                      ),
                    ),
                    rowHeight: 100,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Método para parsear fechas
  DateTime? _parseDate(String dateStr) {
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // año
          int.parse(parts[1]), // mes
          int.parse(parts[0]), // día
        );
      }
    } catch (e) {
      // Ignorar errores
    }
    return null;
  }

  // Método para construir botones de filtro
  Widget _buildFilterButton(String label, String filterValue) {
    final isSelected = _calendarFilter == filterValue;
    
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _calendarFilter = filterValue;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected 
            ? Theme.of(context).primaryColor 
            : Colors.grey[200],
        foregroundColor: isSelected 
            ? Colors.white 
            : Colors.grey[700],
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  // Método para construir celdas del calendario con indicadores
  Widget _buildDayCell(
    DateTime day, 
    Map<DateTime, Map<String, int>> requestsByDate,
    {bool isToday = false, bool isSelected = false}
  ) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    final counts = requestsByDate[normalizedDay];
    
    // Filtrar conteos según el filtro seleccionado
    int acceptedCount = 0;
    int rejectedCount = 0;
    int pendingCount = 0;
    
    if (counts != null) {
      if (_calendarFilter == 'all' || _calendarFilter == 'aceptada') {
        acceptedCount = counts['aceptada'] ?? 0;
      }
      if (_calendarFilter == 'all' || _calendarFilter == 'rechazada') {
        rejectedCount = counts['rechazada'] ?? 0;
      }
      if (_calendarFilter == 'all' || _calendarFilter == 'pendiente') {
        pendingCount = counts['pendiente'] ?? 0;
      }
    }
    
    return Container(
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: isSelected 
              ? Theme.of(context).primaryColor
              : Colors.grey[300]!,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(
        children: [
          // Número del día en la esquina superior izquierda
          Positioned(
            top: 4,
            left: 6,
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isToday 
                    ? Theme.of(context).primaryColor 
                    : Colors.grey[800],
              ),
            ),
          ),
          // Indicadores de solicitudes centrados
          if (acceptedCount > 0 || rejectedCount > 0 || pendingCount > 0)
            Positioned(
              left: 4,
              right: 4,
              top: 28,
              bottom: 4,
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    if (pendingCount > 0)
                      _buildIndicator(pendingCount, Colors.amber[700]!),
                    if (acceptedCount > 0)
                      _buildIndicator(acceptedCount, Colors.green[600]!),
                    if (rejectedCount > 0)
                      _buildIndicator(rejectedCount, Colors.red[600]!),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Método para construir indicadores de cantidad
  Widget _buildIndicator(int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Widget para la pestaña de solicitudes pendientes
  Widget _buildPendingRequestsTab(AsyncValue<List<VacationRequest>> vacationRequestsAsync) {
    return vacationRequestsAsync.when(
      loading: () => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Cargando solicitudes...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Error al cargar las solicitudes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(vacationRequestsNotifierProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay solicitudes pendientes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Las solicitudes de vacaciones pendientes aparecerán aquí cuando estén disponibles',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.read(vacationRequestsNotifierProvider.notifier).refresh();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return VacationRequestCard(
                request: request,
                onAccept: () async {
                  await _showConfirmationDialog(
                    context,
                    'Aceptar Solicitud',
                    '¿Estás seguro de que deseas aceptar la solicitud de vacaciones de ${request.nombre}?',
                    () async {
                      try {
                        await ref
                            .read(vacationRequestsNotifierProvider.notifier)
                            .acceptRequest(request.id, motivoRechazo: '');
                        if (context.mounted) {
                          _showSuccessSnackBar(
                            context,
                            'Solicitud aceptada exitosamente',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          _showErrorSnackBar(
                            context,
                            'Error al aceptar la solicitud',
                          );
                        }
                      }
                    },
                  );
                },
                onReject: () async {
                  await _showRejectDialog(
                    context,
                    request.nombre,
                    (String motivo) async {
                      try {
                        await ref
                            .read(vacationRequestsNotifierProvider.notifier)
                            .rejectRequest(request.id, motivoRechazo: motivo);
                        if (context.mounted) {
                          _showSuccessSnackBar(
                            context,
                            'Solicitud rechazada exitosamente',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          _showErrorSnackBar(
                            context,
                            'Error al rechazar la solicitud',
                          );
                        }
                      }
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  // Widget para la pestaña de solicitudes aceptadas
  Widget _buildAcceptedRequestsTab() {
    final acceptedVacationRequestsAsync = ref.watch(acceptedVacationRequestsNotifierProvider);
    
    return acceptedVacationRequestsAsync.when(
      loading: () => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Cargando vacaciones aprobadas...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Error al cargar las vacaciones',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(acceptedVacationRequestsNotifierProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.beach_access_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay vacaciones aprobadas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Las vacaciones aprobadas aparecerán aquí cuando estén disponibles',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.read(acceptedVacationRequestsNotifierProvider.notifier).refresh();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return AcceptedVacationCard(request: request);
            },
          ),
        );
      },
    );
  }

  // Widget para la pestaña de solicitudes rechazadas
  Widget _buildRejectedRequestsTab() {
    final rejectedVacationRequestsAsync = ref.watch(rejectedVacationRequestsNotifierProvider);
    
    return rejectedVacationRequestsAsync.when(
      loading: () => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Cargando vacaciones rechazadas...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Error al cargar las vacaciones',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(rejectedVacationRequestsNotifierProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cancel_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay vacaciones rechazadas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Las vacaciones rechazadas aparecerán aquí cuando estén disponibles',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.read(rejectedVacationRequestsNotifierProvider.notifier).refresh();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return RejectedVacationCard(request: request);
            },
          ),
        );
      },
    );
  }

  Future<void> _showConfirmationDialog(
    BuildContext context,
    String title,
    String message,
    VoidCallback onConfirm,
  ) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                onConfirm();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    String nombreSolicitante,
    Function(String) onConfirm,
  ) async {
    final TextEditingController motivoController = TextEditingController();
    final ValueNotifier<bool> isButtonEnabled = ValueNotifier<bool>(false);

    motivoController.addListener(() {
      isButtonEnabled.value = motivoController.text.trim().isNotEmpty;
    });

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Rechazar Solicitud',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Estás seguro de que deseas rechazar la solicitud de vacaciones de $nombreSolicitante?',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              Text(
                'Motivo del rechazo:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: motivoController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Escribe el motivo del rechazo...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                motivoController.dispose();
                isButtonEnabled.dispose();
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancelar'),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: isButtonEnabled,
              builder: (context, isEnabled, child) {
                return ElevatedButton(
                  onPressed: isEnabled
                      ? () {
                          final motivo = motivoController.text.trim();
                          motivoController.dispose();
                          isButtonEnabled.dispose();
                          Navigator.of(dialogContext).pop();
                          onConfirm(motivo);
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[300],
                    disabledForegroundColor: Colors.grey[600],
                  ),
                  child: const Text('Enviar'),
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class VacationRequestCard extends StatelessWidget {
  final VacationRequest request;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const VacationRequestCard({
    super.key,
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.nombre,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        request.correo,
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.business_rounded,
                    'Departamento',
                    request.departamento,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.calendar_today_rounded,
                    'Fecha de solicitud',
                    request.fecha,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.access_time_rounded,
                    'Cantidad de días',
                    '${request.cantidadDias} días',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.date_range_rounded,
                    'Fechas solicitadas',
                    request.fechas,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Sección de aprobaciones
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 18,
                        color: Colors.blue[700],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Estado de Aprobaciones',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildApprovalRow('Recursos Humanos', request.aprobacionRh),
                  const SizedBox(height: 8),
                  _buildApprovalRow('Líder', request.aprobacionLider),
                  const SizedBox(height: 8),
                  _buildApprovalRow(
                    request.departamento == 'Administración de proyectos' 
                        ? 'Gerente de Operaciones' 
                        : 'Project Manager',
                    request.aprobacionPm,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Rechazar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[300],
                      disabledForegroundColor: Colors.grey[600],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Aceptar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[300],
                      disabledForegroundColor: Colors.grey[600],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalRow(String label, bool? approvalStatus) {
    // Determinar el estado: null = Pendiente, true = Aprobado, false = Rechazado
    final String statusText;
    final Color statusColor;
    final IconData statusIcon;
    
    if (approvalStatus == null) {
      statusText = 'Pendiente';
      statusColor = Colors.amber[700]!;
      statusIcon = Icons.pending_rounded;
    } else if (approvalStatus) {
      statusText = 'Aprobado';
      statusColor = Colors.green[600]!;
      statusIcon = Icons.check_circle_rounded;
    } else {
      statusText = 'Rechazado';
      statusColor = Colors.red[600]!;
      statusIcon = Icons.cancel_rounded;
    }
    
    return Row(
      children: [
        Icon(
          statusIcon,
          size: 18,
          color: statusColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ),
      ],
    );
  }
}

class AcceptedVacationCard extends StatelessWidget {
  final VacationRequest request;

  const AcceptedVacationCard({
    super.key,
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.nombre,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        request.correo,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: Colors.green[700],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Aprobada',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.business_rounded,
                    'Departamento',
                    request.departamento,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.calendar_today_rounded,
                    'Fecha de solicitud',
                    request.fecha,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.access_time_rounded,
                    'Cantidad de días',
                    '${request.cantidadDias} días',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.date_range_rounded,
                    'Fechas de vacaciones',
                    request.fechas,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.green.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.green[700],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Esta solicitud de vacaciones ha sido aprobada y está activa.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green[700],
                        fontWeight: FontWeight.w500,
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

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}