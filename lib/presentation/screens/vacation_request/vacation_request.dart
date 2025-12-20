import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../providers/vacation_request_provider.dart';
import '../../../domain/entities/vacation_request.dart';
import '../../../domain/entities/pm_approval.dart';
import '../../widgets/sidebar_widget.dart';
import 'rejected_vacation_card.dart';
import '../../../data/services/collaborator_service.dart';
import '../../../data/repositories/pm_approval_repository.dart';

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
  
  // Variables para búsqueda y filtros
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedDepartmentFilter = 'Todos';
  String _selectedMonthFilter = 'Todos';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: 0);
    _selectedDay = _focusedDay;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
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

  // Método para filtrar solicitudes
  List<VacationRequest> _filterRequests(List<VacationRequest> requests) {
    return requests.where((request) {
      // Filtro por búsqueda (nombre)
      final matchesSearch = _searchQuery.isEmpty ||
          request.nombre.toLowerCase().contains(_searchQuery.toLowerCase());
      
      // Filtro por departamento
      final matchesDepartment = _selectedDepartmentFilter == 'Todos' ||
          request.departamento == _selectedDepartmentFilter;
      
      // Filtro por mes
      bool matchesMonth = true;
      if (_selectedMonthFilter != 'Todos') {
        // Formato de fecha: "DD de mes de YYYY" (ej: "11 de diciembre de 2025")
        final fechaLower = request.fecha.toLowerCase();
        final mesSeleccionadoLower = _selectedMonthFilter.toLowerCase();
        
        // Verificar si la fecha contiene el nombre del mes seleccionado
        matchesMonth = fechaLower.contains(mesSeleccionadoLower);
      }
      
      return matchesSearch && matchesDepartment && matchesMonth;
    }).toList();
  }
  
  // Método para obtener el nombre del mes
  String _getMonthName(int month) {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month - 1];
  }
  
  // Método para obtener departamentos únicos
  List<String> _getUniqueDepartments(List<VacationRequest> requests) {
    final departments = requests.map((r) => r.departamento).toSet().toList();
    departments.sort();
    return ['Todos', ...departments];
  }
  
  // Método para obtener todos los meses del año
  List<String> _getAllMonths() {
    return [
      'Todos',
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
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
        
        // Aplicar filtros
        final filteredRequests = _filterRequests(requests);

        return Column(
          children: [
            // Barra de búsqueda y filtros
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                children: [
                  // Campo de búsqueda
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Filtros
                  Row(
                    children: [
                      const Text(
                        'Filtros:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Filtro de departamento
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedDepartmentFilter,
                          decoration: InputDecoration(
                            labelText: 'Departamento',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getUniqueDepartments(requests)
                              .map((dept) => DropdownMenuItem(
                                    value: dept,
                                    child: Text(
                                      dept,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDepartmentFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Filtro de mes
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedMonthFilter,
                          decoration: InputDecoration(
                            labelText: 'Mes',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getAllMonths()
                              .map((month) => DropdownMenuItem(
                                    value: month,
                                    child: Text(
                                      month,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedMonthFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Lista de solicitudes
            Expanded(
              child: filteredRequests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No se encontraron solicitudes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Intenta ajustar los filtros de búsqueda',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.read(vacationRequestsNotifierProvider.notifier).refresh();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Text(
                                      'Solicitudes Pendientes',
                                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.amber[100],
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${filteredRequests.length} de ${requests.length}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.amber[900],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: filteredRequests.length,
                                  separatorBuilder: (context, index) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final request = filteredRequests[index];
                                    return _buildCompactRequestItem(context, request);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  // Widget compacto para cada solicitud en la lista
  Widget _buildCompactRequestItem(BuildContext context, VacationRequest request) {
    return InkWell(
      onTap: () {
        _showRequestDetailDialog(context, request);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.person_rounded,
                color: Theme.of(context).primaryColor,
                size: 24,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          request.departamento,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: Colors.amber[900],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${request.cantidadDias} día${request.cantidadDias != 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber[900],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  request.fecha,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey[400],
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  // Diálogo con los detalles completos de la solicitud
  void _showRequestDetailDialog(BuildContext context, VacationRequest request) {
    showDialog(
      context: context,
      builder: (dialogContext) => _VacationRequestDetailDialog(
        request: request,
        parentContext: context,
        parentRef: ref,
      ),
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
        
        final filteredRequests = _filterRequests(requests);

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Filtros:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedDepartmentFilter,
                          decoration: InputDecoration(
                            labelText: 'Departamento',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getUniqueDepartments(requests)
                              .map((dept) => DropdownMenuItem(
                                    value: dept,
                                    child: Text(
                                      dept,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDepartmentFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedMonthFilter,
                          decoration: InputDecoration(
                            labelText: 'Mes',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getAllMonths()
                              .map((month) => DropdownMenuItem(
                                    value: month,
                                    child: Text(
                                      month,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedMonthFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filteredRequests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No se encontraron solicitudes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Intenta ajustar los filtros de búsqueda',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.read(acceptedVacationRequestsNotifierProvider.notifier).refresh();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Text(
                                      'Solicitudes Aprobadas',
                                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green[100],
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${filteredRequests.length} de ${requests.length}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.green[900],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: filteredRequests.length,
                                  separatorBuilder: (context, index) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final request = filteredRequests[index];
                                    return _buildCompactAcceptedRequestItem(context, request);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCompactAcceptedRequestItem(BuildContext context, VacationRequest request) {
    return InkWell(
      onTap: () {
        _showAcceptedRequestDetailDialog(context, request);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.green,
                size: 24,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          request.departamento,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 12,
                        color: Colors.green[900],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${request.cantidadDias} día${request.cantidadDias != 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green[900],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  request.fecha,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey[400],
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  void _showAcceptedRequestDetailDialog(BuildContext context, VacationRequest request) {
    showDialog(
      context: context,
      builder: (dialogContext) => _AcceptedVacationRequestDetailDialog(
        request: request,
      ),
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
        
        final filteredRequests = _filterRequests(requests);

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Filtros:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedDepartmentFilter,
                          decoration: InputDecoration(
                            labelText: 'Departamento',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getUniqueDepartments(requests)
                              .map((dept) => DropdownMenuItem(
                                    value: dept,
                                    child: Text(
                                      dept,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDepartmentFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedMonthFilter,
                          decoration: InputDecoration(
                            labelText: 'Mes',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _getAllMonths()
                              .map((month) => DropdownMenuItem(
                                    value: month,
                                    child: Text(
                                      month,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedMonthFilter = value ?? 'Todos';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filteredRequests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No se encontraron solicitudes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Intenta ajustar los filtros de búsqueda',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.read(rejectedVacationRequestsNotifierProvider.notifier).refresh();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Text(
                                      'Solicitudes Rechazadas',
                                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red[100],
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${filteredRequests.length} de ${requests.length}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.red[900],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: filteredRequests.length,
                                  separatorBuilder: (context, index) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final request = filteredRequests[index];
                                    return _buildCompactRejectedRequestItem(context, request);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCompactRejectedRequestItem(BuildContext context, VacationRequest request) {
    return InkWell(
      onTap: () {
        _showRejectedRequestDetailDialog(context, request);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.red,
                size: 24,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          request.departamento,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cancel_rounded,
                        size: 12,
                        color: Colors.red[900],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${request.cantidadDias} día${request.cantidadDias != 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.red[900],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  request.fecha,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey[400],
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  void _showRejectedRequestDetailDialog(BuildContext context, VacationRequest request) {
    showDialog(
      context: context,
      builder: (dialogContext) => _RejectedVacationRequestDetailDialog(
        request: request,
      ),
    );
  }
}

// Widget separado para el diálogo de detalles con estado
class _VacationRequestDetailDialog extends ConsumerStatefulWidget {
  final VacationRequest request;
  final BuildContext parentContext;
  final WidgetRef parentRef;

  const _VacationRequestDetailDialog({
    required this.request,
    required this.parentContext,
    required this.parentRef,
  });

  @override
  ConsumerState<_VacationRequestDetailDialog> createState() => _VacationRequestDetailDialogState();
}

class _VacationRequestDetailDialogState extends ConsumerState<_VacationRequestDetailDialog> {
  final CollaboratorService _collaboratorService = CollaboratorService();
  int? _remainingVacationDays;
  bool _isLoadingDays = true;

  @override
  void initState() {
    super.initState();
    _fetchRemainingVacationDays();
  }

  Future<void> _fetchRemainingVacationDays() async {
    try {
      final days = await _collaboratorService.getRemainingVacationDays(widget.request.correo);
      if (mounted) {
        setState(() {
          _remainingVacationDays = days;
          _isLoadingDays = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingDays = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: Theme.of(context).primaryColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.request.nombre,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.request.correo,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Información de la Solicitud',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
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
                          _buildDetailRow(
                            Icons.business_rounded,
                            'Departamento',
                            widget.request.departamento,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.calendar_today_rounded,
                            'Fecha de solicitud',
                            widget.request.fecha,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.date_range_rounded,
                            'Fechas solicitadas',
                            widget.request.fechas,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.access_time_rounded,
                            'Cantidad de días solicitados',
                            '${widget.request.cantidadDias} días',
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.beach_access_rounded,
                            'Días de vacaciones restantes',
                            _isLoadingDays 
                                ? 'Cargando...' 
                                : _remainingVacationDays != null 
                                    ? '$_remainingVacationDays días' 
                                    : 'No disponible',
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.calculate_rounded,
                            'Días restantes si se acepta solicitud',
                            _isLoadingDays 
                                ? 'Cargando...' 
                                : _remainingVacationDays != null 
                                    ? '${_remainingVacationDays! - widget.request.cantidadDias} días' 
                                    : 'No disponible',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Estado de Aprobaciones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 16),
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
                        children: [
                          _buildApprovalRow('Recursos Humanos', widget.request.aprobacionRh),
                          const SizedBox(height: 10),
                          _buildApprovalRow('Líder', widget.request.aprobacionLider),
                          const SizedBox(height: 10),
                          _buildApprovalRow(
                            widget.request.departamento == 'Administración de proyectos'
                                ? 'Gerente de Operaciones'
                                : 'Project Manager',
                            widget.request.aprobacionPm,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            if (widget.request.aprobacionRh == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _showRejectDialog(
                            widget.parentContext,
                            widget.request.nombre,
                            (String motivo) async {
                              try {
                                await widget.parentRef
                                    .read(vacationRequestsNotifierProvider.notifier)
                                    .rejectRequest(widget.request.id, motivoRechazo: motivo);
                                if (widget.parentContext.mounted) {
                                  _showSuccessSnackBar(
                                    widget.parentContext,
                                    'Solicitud rechazada exitosamente',
                                  );
                                }
                              } catch (e) {
                                if (widget.parentContext.mounted) {
                                  _showErrorSnackBar(
                                    widget.parentContext,
                                    'Error al rechazar la solicitud',
                                  );
                                }
                              }
                            },
                          );
                        },
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Rechazar'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _showConfirmationDialog(
                            widget.parentContext,
                            'Aceptar Solicitud',
                            '¿Estás seguro de que deseas aceptar la solicitud de vacaciones de ${widget.request.nombre}?',
                            () async {
                              try {
                                await widget.parentRef
                                    .read(vacationRequestsNotifierProvider.notifier)
                                    .acceptRequest(widget.request.id, motivoRechazo: '');
                                if (widget.parentContext.mounted) {
                                  _showSuccessSnackBar(
                                    widget.parentContext,
                                    'Solicitud aceptada exitosamente',
                                  );
                                }
                              } catch (e) {
                                if (widget.parentContext.mounted) {
                                  _showErrorSnackBar(
                                    widget.parentContext,
                                    'Error al aceptar la solicitud',
                                  );
                                }
                              }
                            },
                          );
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Aceptar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalRow(String label, bool? approvalStatus) {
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

  void _showRejectDialog(
    BuildContext context,
    String nombreSolicitante,
    Function(String) onConfirm,
  ) {
    final TextEditingController motivoController = TextEditingController();
    final ValueNotifier<bool> isButtonEnabled = ValueNotifier<bool>(false);

    motivoController.addListener(() {
      isButtonEnabled.value = motivoController.text.trim().isNotEmpty;
    });

    showDialog<void>(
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

  void _showConfirmationDialog(
    BuildContext context,
    String title,
    String message,
    VoidCallback onConfirm,
  ) {
    showDialog<void>(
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

class _AcceptedVacationRequestDetailDialog extends StatelessWidget {
  final VacationRequest request;

  const _AcceptedVacationRequestDetailDialog({
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.green,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.nombre,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          request.correo,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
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
                      color: Colors.green.withOpacity(0.2),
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
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Información de la Solicitud',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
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
                          _buildDetailRow(
                            Icons.business_rounded,
                            'Departamento',
                            request.departamento,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.calendar_today_rounded,
                            'Fecha de solicitud',
                            request.fecha,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.date_range_rounded,
                            'Fechas solicitadas',
                            request.fechas,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.access_time_rounded,
                            'Cantidad de días solicitados',
                            '${request.cantidadDias} días',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Estado de Aprobaciones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 16),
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
                        children: [
                          _buildApprovalRow('Recursos Humanos', request.aprobacionRh),
                          const SizedBox(height: 10),
                          _buildApprovalRow('Líder', request.aprobacionLider),
                          const SizedBox(height: 10),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalRow(String label, bool? approvalStatus) {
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

class _RejectedVacationRequestDetailDialog extends StatefulWidget {
  final VacationRequest request;

  const _RejectedVacationRequestDetailDialog({
    required this.request,
  });

  @override
  State<_RejectedVacationRequestDetailDialog> createState() => _RejectedVacationRequestDetailDialogState();
}

class _RejectedVacationRequestDetailDialogState extends State<_RejectedVacationRequestDetailDialog> {
  List<PmApproval> _pmApprovals = [];
  bool _isLoadingPmApprovals = true;
  final PmApprovalRepository _pmApprovalRepository = PmApprovalRepository();

  @override
  void initState() {
    super.initState();
    _loadPmApprovals();
  }

  Future<void> _loadPmApprovals() async {
    try {
      print('🚀 Iniciando carga de aprobaciones PM para solicitud ID: ${widget.request.id}');
      final approvals = await _pmApprovalRepository.getPmApprovalsByRequestId(widget.request.id);
      print('✅ Aprobaciones cargadas: ${approvals.length}');
      if (mounted) {
        setState(() {
          _pmApprovals = approvals;
          _isLoadingPmApprovals = false;
        });
        print('🎨 UI actualizada con ${_pmApprovals.length} aprobaciones');
      }
    } catch (e) {
      print('❌ Error al cargar aprobaciones PM: $e');
      if (mounted) {
        setState(() {
          _isLoadingPmApprovals = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.red,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.request.nombre,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.request.correo,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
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
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cancel_rounded,
                          size: 14,
                          color: Colors.red[700],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Rechazada',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.red[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Información de la Solicitud',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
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
                          _buildDetailRow(
                            Icons.business_rounded,
                            'Departamento',
                            widget.request.departamento,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.calendar_today_rounded,
                            'Fecha de solicitud',
                            widget.request.fecha,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.date_range_rounded,
                            'Fechas solicitadas',
                            widget.request.fechas,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.access_time_rounded,
                            'Cantidad de días solicitados',
                            '${widget.request.cantidadDias} días',
                          ),
                        ],
                      ),
                    ),
                    if ((widget.request.motivoRechazoRh != null && widget.request.motivoRechazoRh!.isNotEmpty) ||
                        (widget.request.motivoRechazoLider != null && widget.request.motivoRechazoLider!.isNotEmpty)) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Motivos de Rechazo',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (widget.request.motivoRechazoRh != null && widget.request.motivoRechazoRh!.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.business_center_rounded,
                                    color: Colors.red[700],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Recursos Humanos',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red[900],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.request.motivoRechazoRh!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.red[900],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.request.motivoRechazoLider != null && widget.request.motivoRechazoLider!.isNotEmpty)
                          const SizedBox(height: 12),
                      ],
                      if (widget.request.motivoRechazoLider != null && widget.request.motivoRechazoLider!.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    color: Colors.red[700],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Líder',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red[900],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.request.motivoRechazoLider!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.red[900],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Estado de Aprobaciones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 16),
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
                        children: [
                          _buildApprovalRow('Recursos Humanos', widget.request.aprobacionRh),
                          const SizedBox(height: 10),
                          _buildApprovalRow('Líder', widget.request.aprobacionLider),
                          const SizedBox(height: 10),
                          _buildApprovalRow(
                            widget.request.departamento == 'Administración de proyectos'
                                ? 'Gerente de Operaciones'
                                : 'Project Manager',
                            widget.request.aprobacionPm,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Aprobaciones de Project Managers',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_isLoadingPmApprovals)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_pmApprovals.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'No hay aprobaciones de Project Managers registradas para esta solicitud.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ..._pmApprovals.map((pmApproval) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: pmApproval.aprobada ? Colors.green[50] : Colors.red[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: pmApproval.aprobada 
                                      ? Colors.green.withOpacity(0.3) 
                                      : Colors.red.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        pmApproval.aprobada 
                                            ? Icons.check_circle_rounded 
                                            : Icons.cancel_rounded,
                                        color: pmApproval.aprobada 
                                            ? Colors.green[700] 
                                            : Colors.red[700],
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          pmApproval.pmNombre,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: pmApproval.aprobada 
                                                ? Colors.green[900] 
                                                : Colors.red[900],
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: pmApproval.aprobada 
                                              ? Colors.green.withOpacity(0.2) 
                                              : Colors.red.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          pmApproval.aprobada ? 'Aprobado' : 'Rechazado',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: pmApproval.aprobada 
                                                ? Colors.green[900] 
                                                : Colors.red[900],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!pmApproval.aprobada && 
                                      pmApproval.motivoRechazo != null && 
                                      pmApproval.motivoRechazo!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    const Divider(height: 1),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Motivo de rechazo:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      pmApproval.motivoRechazo!,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.red[900],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalRow(String label, bool? approvalStatus) {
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