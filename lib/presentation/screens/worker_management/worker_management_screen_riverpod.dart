import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../domain/entities/worker.dart';
import '../../../data/providers/worker_providers.dart';

class WorkerManagementScreen extends ConsumerStatefulWidget {
  const WorkerManagementScreen({super.key});

  @override
  ConsumerState<WorkerManagementScreen> createState() => _WorkerManagementScreenState();
}

class _WorkerManagementScreenState extends ConsumerState<WorkerManagementScreen> {
  // Estado para la búsqueda y filtros
  final TextEditingController _searchController = TextEditingController();
  String _selectedDepartmentFilter = 'Todos';
  String _selectedStatusFilter = 'Todos';
  
  // Datos de paginación
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  
  // Datos para la tabla
  List<Worker> _workers = [];
  List<Worker> _filteredWorkers = [];
  
  // Controladores para el formulario de nuevo trabajador
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _autogeneratePassword = true;
  int? _selectedDepartmentId;
  
  // Controladores para el formulario de edición de trabajador
  final TextEditingController _editFirstNameController = TextEditingController();
  final TextEditingController _editLastNameController = TextEditingController();
  final TextEditingController _editEmailController = TextEditingController();
  int? _editSelectedDepartmentId;
  
  @override
  void initState() {
    super.initState();
    // Los datos se cargarán automáticamente en el build con Riverpod
  }
  
  void _applyFilters() {
    setState(() {
      _filteredWorkers = _workers.where((worker) {
        // Filtro de búsqueda por texto
        final searchMatch = _searchController.text.isEmpty ||
            worker.fullName.toLowerCase().contains(_searchController.text.toLowerCase()) ||
            worker.email.toLowerCase().contains(_searchController.text.toLowerCase());
        
        // Filtro por departamento
        final departmentMatch = _selectedDepartmentFilter == 'Todos' ||
            worker.departmentName == _selectedDepartmentFilter;
        
        // Filtro por estado
        final statusMatch = _selectedStatusFilter == 'Todos' ||
            (_selectedStatusFilter == 'Activo' && worker.isActive) ||
            (_selectedStatusFilter == 'Inactivo' && !worker.isActive);
        
        return searchMatch && departmentMatch && statusMatch;
      }).toList();
    });
  }
  
  // Opciones para filtros de estado
  final List<String> _statusOptions = [
    'Todos',
    'Activo',
    'Inactivo',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _editFirstNameController.dispose();
    _editLastNameController.dispose();
    _editEmailController.dispose();
    super.dispose();
  }
  
  // Obtener los trabajadores para la página actual
  List<Worker> get _paginatedWorkers {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    
    if (startIndex >= _filteredWorkers.length) {
      return [];
    }
    
    return _filteredWorkers.sublist(
      startIndex, 
      endIndex > _filteredWorkers.length ? _filteredWorkers.length : endIndex
    );
  }
  
  // Calcular el número total de páginas
  int get _totalPages => (_filteredWorkers.length / _itemsPerPage).ceil();


  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Watch the workers provider to get data from API
    final workersAsync = ref.watch(workersProvider((
      page: _currentPage, 
      pageSize: _itemsPerPage
    )));
    
    return Scaffold(
      body: Row(
        children: [
          // Sidebar navigation
          _buildSidebar(context),
          
          // Main content area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestión de Trabajadores',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 24),
                  
                  // Toolbar with search and filters
                  _buildToolbar(context),
                  
                  const SizedBox(height: 24),
                  

                  
                  // Workers table with async state handling
                  Expanded(
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Table header
                            Text(
                              'Trabajadores',
                              style: theme.textTheme.titleLarge!.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Table content with async state handling
                            Expanded(
                              child: workersAsync.when(
                                data: (workers) {
                                  // When we get data, update the workers list and apply filters
                                  if (_workers != workers) {
                                    _workers = workers;
                                    // Apply filters after getting data
                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                      _applyFilters();
                                    });
                                  }
                                  return _buildWorkersTable(context);
                                },
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (error, stackTrace) => Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: Colors.red,
                                        size: 60,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Error al cargar los trabajadores',
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        error.toString(),
                                        style: theme.textTheme.bodyMedium,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: () => ref.refresh(workersProvider((
                                          page: _currentPage,
                                          pageSize: _itemsPerPage
                                        ))),
                                        child: const Text('Reintentar'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            
                            // Pagination
                            if (_filteredWorkers.isNotEmpty) ...[  
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Mostrando ${_paginatedWorkers.length} de ${_filteredWorkers.length} trabajadores',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const Spacer(),
                                  _buildPagination(),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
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
                    context.go('/dashboard');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Análisis de Estados de Ánimo', 
                  Icons.analytics_rounded,
                  onTap: () {
                    context.go('/mood-analysis');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Trabajadores', 
                  Icons.people_alt_rounded,
                  isSelected: true,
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
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colorScheme.onPrimary.withOpacity(0.2),
                      radius: 20,
                      child: Icon(
                        Icons.person,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Admin Usuario',
                            style: TextStyle(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Administrador',
                            style: TextStyle(
                              color: colorScheme.onPrimary.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.logout_rounded,
                        color: colorScheme.onPrimary,
                      ),
                      onPressed: () {
                        // Cerrar sesión y navegar a la pantalla de login
                        context.go('/login');
                      },
                    ),
                  ],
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
          ? colorScheme.primaryContainer 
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
                color: isSelected 
                    ? colorScheme.onPrimaryContainer 
                    : colorScheme.onPrimary,
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: isSelected 
                        ? colorScheme.onPrimaryContainer 
                        : colorScheme.onPrimary,
                    fontWeight: isSelected 
                        ? FontWeight.w600 
                        : FontWeight.normal,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: colorScheme.onPrimaryContainer,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildToolbar(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primera fila: Botón de añadir y campo de búsqueda
        Row(
          children: [
            // Botón para añadir nuevo trabajador
            ElevatedButton.icon(
              onPressed: () {
                _showAddWorkerModal(context);
              },
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Añadir Nuevo Trabajador'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(width: 16),
            
            // Campo de búsqueda
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, email...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: (value) {
                  _applyFilters();
                },
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 12),
        
        // Segunda fila: Filtros
        Row(
          children: [
            const Text('Filtros:', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(width: 16),
            
            // Filtro de departamento
            ref.watch(departmentsProvider).when(
              data: (departments) {
                // Crear la lista de opciones con 'Todos' al inicio
                final List<String> departmentOptions = ['Todos'];
                for (var dept in departments) {
                  departmentOptions.add(dept.name);
                }
                
                // Asegurar que el valor seleccionado existe en la lista
                if (!departmentOptions.contains(_selectedDepartmentFilter)) {
                  _selectedDepartmentFilter = 'Todos';
                }
                
                return DropdownButton<String>(
                  value: _selectedDepartmentFilter,
                  hint: const Text('Departamento'),
                  underline: Container(),
                  items: departmentOptions.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedDepartmentFilter = newValue;
                        _applyFilters();
                      });
                    }
                  },
                );
              },
              loading: () => const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, __) => DropdownButton<String>(
                value: 'Todos',
                hint: const Text('Departamento'),
                underline: Container(),
                items: const [DropdownMenuItem<String>(
                  value: 'Todos',
                  child: Text('Todos'),
                )],
                onChanged: (String? newValue) {},
              ),
            ),
            
            const SizedBox(width: 24),
            
            // Filtro de estado
            DropdownButton<String>(
              value: _selectedStatusFilter,
              hint: const Text('Estado'),
              items: _statusOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _selectedStatusFilter = newValue!;
                  _applyFilters();
                });
              },
            ),
            
            const Spacer(),
            
            // Contador de resultados
            Text(
              'Total: ${_filteredWorkers.length} trabajadores',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildWorkersTable(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(
            Theme.of(context).colorScheme.surfaceVariant,
          ),
          columns: const [
            DataColumn(label: Text('ID')),
            DataColumn(label: Text('Nombre Completo')),
            DataColumn(label: Text('Correo Electrónico')),
            DataColumn(label: Text('Departamento')),
            DataColumn(label: Text('Fecha de Registro')),
            DataColumn(label: Text('Último Acceso')),
            DataColumn(label: Text('Estado')),
            DataColumn(label: Text('Acciones')),
          ],
          rows: _paginatedWorkers.map((worker) {
            return DataRow(
              cells: [
                DataCell(Text(worker.id.toString())),
                DataCell(Text(worker.fullName)),
                DataCell(Text(worker.email)),
                DataCell(Text(worker.departmentName)),
                DataCell(Text(DateFormat('dd/MM/yyyy').format(worker.registrationDate))),
                DataCell(worker.lastAccess != null
                    ? Text(DateFormat('dd/MM/yyyy').format(worker.lastAccess!))
                    : const Text('Nunca', style: TextStyle(fontStyle: FontStyle.italic))),
                DataCell(_buildStatusBadge(worker.isActive)),
                DataCell(_buildActionButtons(context, worker)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
  
  Widget _buildPagination() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _currentPage > 1
              ? () {
                  setState(() {
                    _currentPage--;
                  });
                }
              : null,
        ),
        const SizedBox(width: 16),
        ..._buildPageNumbers(),
        const SizedBox(width: 16),
        IconButton(
          icon: const Icon(Icons.arrow_forward),
          onPressed: _currentPage < _totalPages
              ? () {
                  setState(() {
                    _currentPage++;
                  });
                }
              : null,
        ),
      ],
    );
  }
  
  // Construir los números de página para la paginación
  List<Widget> _buildPageNumbers() {
    final List<Widget> pageNumbers = [];
    
    // Mostrar un número limitado de páginas para evitar sobrecarga
    final int startPage = _currentPage > 2 ? _currentPage - 2 : 1;
    final int endPage = startPage + 4 > _totalPages ? _totalPages : startPage + 4;
    
    for (int i = startPage; i <= endPage; i++) {
      pageNumbers.add(
        InkWell(
          onTap: () {
            setState(() {
              _currentPage = i;
            });
          },
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: i == _currentPage ? Theme.of(context).colorScheme.primary : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '$i',
              style: TextStyle(
                color: i == _currentPage ? Theme.of(context).colorScheme.onPrimary : null,
                fontWeight: i == _currentPage ? FontWeight.bold : null,
              ),
            ),
          ),
        ),
      );
      
      if (i < endPage) {
        pageNumbers.add(const SizedBox(width: 8));
      }
    }
    
    return pageNumbers;
  }
  
  // Construir el indicador de estado (activo/inactivo)
  Widget _buildStatusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isActive ? 'Activo' : 'Inactivo',
        style: TextStyle(
          color: isActive ? Colors.green.shade800 : Colors.red.shade800,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
    );
  }
  
  // Construir los botones de acción para cada fila
  Widget _buildActionButtons(BuildContext context, Worker worker) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Botón de editar
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20),
          tooltip: 'Editar',
          onPressed: () {
            _showEditWorkerModal(context, worker);
          },
        ),
        
        // Botón de activar/desactivar
        IconButton(
          icon: Icon(
            worker.isActive ? Icons.person_off_outlined : Icons.person_outlined,
            size: 20,
          ),
          tooltip: worker.isActive ? 'Desactivar' : 'Activar',
          onPressed: () {
            _toggleWorkerStatus(context, worker);
          },
        ),
        
        // Botón de eliminar
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          tooltip: 'Eliminar',
          onPressed: () {
            _showDeleteWorkerConfirmation(context, worker);
          },
        ),
        
        // Botón de restablecer contraseña
        IconButton(
          icon: const Icon(Icons.key_outlined, size: 20),
          tooltip: 'Restablecer contraseña',
          onPressed: () {
            _showResetPasswordConfirmation(context, worker);
          },
        ),
      ],
    );
  }
  
  // Modal para añadir un nuevo trabajador
  void _showAddWorkerModal(BuildContext context) {
    // Limpiar los controladores
    _firstNameController.clear();
    _lastNameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _autogeneratePassword = true;
    _selectedDepartmentId = null;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Añadir Nuevo Trabajador'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre
                TextField(
                  controller: _firstNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ingrese el nombre',
                  ),
                ),
                const SizedBox(height: 16),
                
                // Apellido
                TextField(
                  controller: _lastNameController,
                  decoration: const InputDecoration(
                    labelText: 'Apellido',
                    hintText: 'Ingrese el apellido',
                  ),
                ),
                const SizedBox(height: 16),
                
                // Email
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Ingrese el email',
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                
                // Departamento
                Consumer(
                  builder: (context, ref, child) {
                    final departmentsAsync = ref.watch(departmentsProvider);
                    
                    return departmentsAsync.when(
                      data: (departments) {
                        return DropdownButtonFormField<int>(
                          decoration: const InputDecoration(
                            labelText: 'Departamento',
                            hintText: 'Seleccione un departamento',
                          ),
                          value: _selectedDepartmentId,
                          items: departments.map((department) {
                            return DropdownMenuItem<int>(
                              value: department.id,
                              child: Text(department.name),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDepartmentId = value;
                            });
                          },
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error: (error, stack) => Text('Error: $error'),
                    );
                  },
                ),
                const SizedBox(height: 16),
                
                // Autogenerar contraseña
                StatefulBuilder(
                  builder: (context, setState) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: _autogeneratePassword,
                              onChanged: (value) {
                                setState(() {
                                  _autogeneratePassword = value ?? true;
                                });
                              },
                            ),
                            const Text('Autogenerar contraseña'),
                          ],
                        ),
                        if (!_autogeneratePassword) ...[  
                          const SizedBox(height: 8),
                          TextField(
                            controller: _passwordController,
                            decoration: const InputDecoration(
                              labelText: 'Contraseña',
                              hintText: 'Ingrese la contraseña',
                            ),
                            obscureText: true,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          Consumer(
            builder: (context, ref, child) {
              return ElevatedButton(
                onPressed: () async {
                  // Validar campos
                  if (_firstNameController.text.isEmpty ||
                      _lastNameController.text.isEmpty ||
                      _emailController.text.isEmpty ||
                      _selectedDepartmentId == null ||
                      (!_autogeneratePassword && _passwordController.text.isEmpty)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Por favor complete todos los campos')),
                    );
                    return;
                  }
                  
                  // Mostrar indicador de carga
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(child: CircularProgressIndicator()),
                  );
                  
                  try {
                    // Llamar al provider para añadir el trabajador
                    final addWorker = ref.read(addWorkerProvider);
                    await addWorker(
                      firstName: _firstNameController.text,
                      lastName: _lastNameController.text,
                      email: _emailController.text,
                      autogeneratePassword: _autogeneratePassword,
                      password: _autogeneratePassword ? null : _passwordController.text,
                      departmentId: _selectedDepartmentId!,
                    );
                    
                    // Cerrar el diálogo de carga
                    Navigator.of(context).pop();
                    
                    // Cerrar el modal
                    Navigator.of(context).pop();
                    
                    // Mostrar mensaje de éxito
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Trabajador añadido con éxito')),
                    );
                    
                    // Actualizar la lista de trabajadores
                    ref.invalidate(workersProvider);
                    
                  } catch (e) {
                    // Cerrar el diálogo de carga
                    Navigator.of(context).pop();
                    
                    // Mostrar mensaje de error
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al añadir trabajador: $e')),
                    );
                  }
                },
                child: const Text('Guardar'),
              );
            },
          ),
        ],
      ),
    );
  }
  
  // Helper para mostrar un diálogo de carga que se cierra automáticamente
  void _showLoadingDialog(BuildContext context, {required ValueNotifier<bool> isLoading}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return ValueListenableBuilder<bool>(
            valueListenable: isLoading,
            builder: (context, isLoadingValue, _) {
              if (!isLoadingValue && Navigator.canPop(dialogContext)) {
                // Cerrar el diálogo automáticamente cuando isLoading cambia a false
                Future.microtask(() => Navigator.of(dialogContext).pop());
                return const SizedBox.shrink();
              }
              return const Center(child: CircularProgressIndicator());
            },
          );
        },
      ),
    );
  }
  
  void _toggleWorkerStatus(BuildContext context, Worker worker) {
    // Mostrar diálogo de confirmación
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(worker.isActive ? 'Desactivar Trabajador' : 'Activar Trabajador'),
        content: Text(
          worker.isActive 
            ? '¿Está seguro que desea desactivar a ${worker.fullName}?'
            : '¿Está seguro que desea activar a ${worker.fullName}?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              // Cerrar el diálogo de confirmación
              Navigator.of(dialogContext).pop();
              
              // Ejecutar la actualización en un método separado para evitar problemas con el contexto
              _executeWorkerStatusUpdate(context, worker);
            },
            child: Text(worker.isActive ? 'Desactivar' : 'Activar'),
          ),
        ],
      ),
    );
  }
  
  // Método separado para ejecutar la actualización del estado del trabajador
  Future<void> _executeWorkerStatusUpdate(BuildContext context, Worker worker) async {
    // Guardar una referencia al BuildContext original
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Crear un notificador para controlar el estado de carga
    final isLoading = ValueNotifier<bool>(true);
    
    // Capturar la referencia a Riverpod antes de cualquier operación asíncrona
    final updateWorkerFunction = ref.read(updateWorkerProvider);
    final workersProviderRef = workersProvider;
    
    // Mostrar indicador de carga
    _showLoadingDialog(context, isLoading: isLoading);
    
    try {
      // Determinar el nuevo status (inverso al actual)
      final newStatus = worker.isActive ? 'inactive' : 'active';
      
      // Llamar a la función de actualización
      await updateWorkerFunction(
        id: worker.id,
        firstName: worker.firstName,
        lastName: worker.lastName,
        email: worker.email,
        status: newStatus,
        departmentId: worker.departmentId,
      );
      
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de éxito
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(
          worker.isActive 
            ? 'Trabajador desactivado con éxito'
            : 'Trabajador activado con éxito'
        )),
      );
      
      // Actualizar la lista de trabajadores de forma segura
      if (mounted) {
        setState(() {
          // No es necesario hacer nada aquí, solo forzar un rebuild
        });
        
        // Invalidar el provider para forzar una recarga de forma segura
        Future.microtask(() {
          if (mounted) {
            ref.invalidate(workersProviderRef);
          }
        });
      }
      
    } catch (e) {
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de error
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error al actualizar estado del trabajador: $e')),
      );
    }
  }

  void _showEditWorkerModal(BuildContext context, Worker worker) {
    // Inicializar los controladores con los datos del trabajador
    _editFirstNameController.text = worker.firstName;
    _editLastNameController.text = worker.lastName;
    _editEmailController.text = worker.email;
    _editSelectedDepartmentId = worker.departmentId;
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Editar Trabajador'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Consumer(
              builder: (_, consumerRef, __) {
                // Obtener la lista de departamentos
                final departmentsAsync = consumerRef.watch(departmentsProvider);
                
                return departmentsAsync.when(
                  data: (departments) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _editFirstNameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre',
                            hintText: 'Ingrese el nombre',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _editLastNameController,
                          decoration: const InputDecoration(
                            labelText: 'Apellido',
                            hintText: 'Ingrese el apellido',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _editEmailController,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            hintText: 'Ingrese el correo electrónico',
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        StatefulBuilder(
                          builder: (context, setDropdownState) {
                            return DropdownButtonFormField<int>(
                              decoration: const InputDecoration(
                                labelText: 'Departamento',
                                hintText: 'Seleccione un departamento',
                              ),
                              value: _editSelectedDepartmentId,
                              items: departments.map((department) {
                                return DropdownMenuItem<int>(
                                  value: department.id,
                                  child: Text(department.name),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setDropdownState(() {
                                  _editSelectedDepartmentId = value;
                                });
                              },
                            );
                          },
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, stack) => Text('Error al cargar departamentos: $error'),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              // Validar campos
              if (_editFirstNameController.text.isEmpty ||
                  _editLastNameController.text.isEmpty ||
                  _editEmailController.text.isEmpty ||
                  _editSelectedDepartmentId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Por favor complete todos los campos')),
                );
                return;
              }
              
              // Cerrar el modal de edición
              Navigator.of(dialogContext).pop();
              
              // Ejecutar la actualización en un método separado para evitar problemas con el contexto
              _executeWorkerUpdate(context, worker);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
  
  // Método separado para ejecutar la actualización del trabajador
  Future<void> _executeWorkerUpdate(BuildContext context, Worker worker) async {
    // Guardar una referencia al BuildContext original
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Crear un notificador para controlar el estado de carga
    final isLoading = ValueNotifier<bool>(true);
    
    // Capturar la referencia a Riverpod antes de cualquier operación asíncrona
    final updateWorkerFunction = ref.read(updateWorkerProvider);
    final workersProviderRef = workersProvider;
    
    // Guardar los valores de los controladores antes de operaciones asíncronas
    final firstName = _editFirstNameController.text;
    final lastName = _editLastNameController.text;
    final email = _editEmailController.text;
    final departmentId = _editSelectedDepartmentId!;
    
    // Mostrar indicador de carga
    _showLoadingDialog(context, isLoading: isLoading);
    
    try {
      // Determinar el status a enviar basado en isActive
      final status = worker.isActive ? 'active' : 'inactive';
      
      // Llamar a la función de actualización
      await updateWorkerFunction(
        id: worker.id,
        firstName: firstName,
        lastName: lastName,
        email: email,
        status: status,
        departmentId: departmentId,
      );
      
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de éxito
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Trabajador actualizado con éxito')),
      );
      
      // Actualizar la lista de trabajadores de forma segura
      if (mounted) {
        setState(() {
          // No es necesario hacer nada aquí, solo forzar un rebuild
        });
        
        // Invalidar el provider para forzar una recarga de forma segura
        Future.microtask(() {
          if (mounted) {
            ref.invalidate(workersProviderRef);
          }
        });
      }
      
    } catch (e) {
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de error
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error al actualizar trabajador: $e')),
      );
    }
  }
  
  // Mostrar diálogo de confirmación para eliminar un trabajador
  void _showDeleteWorkerConfirmation(BuildContext context, Worker worker) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text(
          '¿Está seguro que desea eliminar al trabajador ${worker.fullName}? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              // Cerrar el diálogo de confirmación
              Navigator.of(dialogContext).pop();
              
              // Ejecutar la eliminación en un método separado
              _executeWorkerDeletion(context, worker);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
  
  // Método separado para ejecutar la eliminación del trabajador
  Future<void> _executeWorkerDeletion(BuildContext context, Worker worker) async {
    // Guardar una referencia al BuildContext original
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Crear un notificador para controlar el estado de carga
    final isLoading = ValueNotifier<bool>(true);
    
    // Capturar la referencia a Riverpod antes de cualquier operación asíncrona
    final deleteWorkerFunction = ref.read(deleteWorkerProvider);
    final workersProviderRef = workersProvider;
    
    // Mostrar indicador de carga
    _showLoadingDialog(context, isLoading: isLoading);
    
    try {
      // Llamar a la función de eliminación
      await deleteWorkerFunction(
        id: worker.id,
      );
      
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de éxito
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Trabajador eliminado con éxito')),
      );
      
      // Actualizar la lista de trabajadores de forma segura
      if (mounted) {
        setState(() {
          // Eliminar el trabajador de la lista local para una actualización inmediata
          _workers.removeWhere((w) => w.id == worker.id);
          _filteredWorkers.removeWhere((w) => w.id == worker.id);
        });
        
        // Invalidar el provider para forzar una recarga de forma segura
        Future.microtask(() {
          if (mounted) {
            ref.invalidate(workersProviderRef);
          }
        });
      }
      
    } catch (e) {
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de error
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error al eliminar trabajador: $e')),
      );
    }
  }
  
  // Mostrar diálogo de confirmación para restablecer la contraseña de un trabajador
  void _showResetPasswordConfirmation(BuildContext context, Worker worker) {
    // Controladores para el formulario de restablecimiento de contraseña
    final TextEditingController passwordController = TextEditingController();
    bool autogeneratePassword = true;
    bool obscurePassword = true; // Variable para controlar la visibilidad de la contraseña
    
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Restablecer contraseña'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Restablecer la contraseña para ${worker.fullName}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Generar contraseña automáticamente'),
                  value: autogeneratePassword,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    setDialogState(() {
                      autogeneratePassword = value ?? true;
                    });
                  },
                ),
                if (!autogeneratePassword) ...[  
                  const SizedBox(height: 8),
                  TextField(
                    controller: passwordController,
                    decoration: InputDecoration(
                      labelText: 'Nueva contraseña',
                      border: const OutlineInputBorder(),
                      // Agregar icono para mostrar/ocultar contraseña
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: Theme.of(context).primaryColorDark,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                        tooltip: obscurePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
                      ),
                    ),
                    obscureText: obscurePassword,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                // Validar si se necesita una contraseña manual
                if (!autogeneratePassword && passwordController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Por favor ingrese una contraseña')),
                  );
                  return;
                }
                
                // Cerrar el diálogo de confirmación
                Navigator.of(dialogContext).pop();
                
                // Ejecutar el restablecimiento de contraseña en un método separado
                _executePasswordReset(
                  context, 
                  worker, 
                  autogeneratePassword, 
                  autogeneratePassword ? null : passwordController.text,
                );
              },
              child: const Text('Restablecer'),
            ),
          ],
        ),
      ),
    );
  }
  
  // Método separado para ejecutar el restablecimiento de contraseña
  Future<void> _executePasswordReset(BuildContext context, Worker worker, bool autogeneratePassword, String? password) async {
    // Guardar una referencia al BuildContext original
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Crear un notificador para controlar el estado de carga
    final isLoading = ValueNotifier<bool>(true);
    
    // Capturar la referencia a Riverpod antes de cualquier operación asíncrona
    final updatePasswordFunction = ref.read(updateWorkerPasswordProvider);
    final workersProviderRef = workersProvider;
    
    // Mostrar indicador de carga
    _showLoadingDialog(context, isLoading: isLoading);
    
    try {
      // Llamar a la función de actualización de contraseña
      final result = await updatePasswordFunction(
        id: worker.id,
        autogeneratePassword: autogeneratePassword,
        password: password,
      );
      
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de éxito con la contraseña generada si corresponde
      if (autogeneratePassword && result.containsKey('password')) {
        // Si se generó una contraseña automáticamente, mostrarla al usuario
        _showGeneratedPasswordDialog(context, result['password'] as String);
      } else {
        // Si no se generó una contraseña automáticamente, mostrar mensaje de éxito
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('Contraseña actualizada con éxito')),
        );
      }
      
      // Actualizar la lista de trabajadores de forma segura
      if (mounted) {
        // Invalidar el provider para forzar una recarga de forma segura
        Future.microtask(() {
          if (mounted) {
            ref.invalidate(workersProviderRef);
          }
        });
      }
      
    } catch (e) {
      // Marcar que ya no está cargando para cerrar el diálogo
      isLoading.value = false;
      
      // Mostrar mensaje de error
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error al actualizar contraseña: $e')),
      );
    }
  }
  
  // Mostrar diálogo con la contraseña generada
  void _showGeneratedPasswordDialog(BuildContext context, String generatedPassword) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Contraseña generada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Se ha generado una nueva contraseña para el trabajador:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: SelectableText(
                generatedPassword,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Asegúrese de copiar esta contraseña antes de cerrar este diálogo, ya que no podrá verla nuevamente.',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}
