import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WorkerManagementScreen extends StatefulWidget {
  const WorkerManagementScreen({super.key});

  @override
  State<WorkerManagementScreen> createState() => _WorkerManagementScreenState();
}

// Modelo de datos para los trabajadores
class Worker {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String department;
  final DateTime registrationDate;
  final DateTime? lastAccess;
  final bool isActive;

  Worker({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.department,
    required this.registrationDate,
    this.lastAccess,
    required this.isActive,
  });

  String get fullName => '$firstName $lastName';
}

class _WorkerManagementScreenState extends State<WorkerManagementScreen> {
  // Estado para la búsqueda y filtros
  final TextEditingController _searchController = TextEditingController();
  String _selectedDepartmentFilter = 'Todos';
  String _selectedStatusFilter = 'Todos';
  
  // Datos de paginación
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  
  // Datos de ejemplo para la tabla
  late List<Worker> _workers;
  List<Worker> _filteredWorkers = [];
  
  @override
  void initState() {
    super.initState();
    // Generar datos de ejemplo
    _generateSampleData();
    _applyFilters();
  }
  
  void _generateSampleData() {
    final departments = [
      'Administración', 
      'Recursos Humanos', 
      'Operaciones', 
      'Tecnología', 
      'Ventas'
    ];
    
    _workers = List.generate(45, (index) {
      final now = DateTime.now();
      final daysAgo = index * 7 % 365; // Distribuir fechas a lo largo del año
      
      return Worker(
        id: 'W${1000 + index}',
        firstName: 'Nombre${index + 1}',
        lastName: 'Apellido${index + 1}',
        email: 'trabajador${index + 1}@empresa.com',
        department: departments[index % departments.length],
        registrationDate: now.subtract(Duration(days: daysAgo + 30)),
        lastAccess: index % 5 == 0 ? null : now.subtract(Duration(days: index % 30)),
        isActive: index % 7 != 0, // Algunos inactivos para demostración
      );
    });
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
            worker.department == _selectedDepartmentFilter;
        
        // Filtro por estado
        final statusMatch = _selectedStatusFilter == 'Todos' ||
            (_selectedStatusFilter == 'Activo' && worker.isActive) ||
            (_selectedStatusFilter == 'Inactivo' && !worker.isActive);
        
        return searchMatch && departmentMatch && statusMatch;
      }).toList();
    });
  }
  
  // Opciones para filtros
  final List<String> _departmentOptions = [
    'Todos',
    'Administración',
    'Recursos Humanos',
    'Operaciones',
    'Tecnología',
    'Ventas',
  ];
  
  final List<String> _statusOptions = [
    'Todos',
    'Activo',
    'Inactivo',
  ];

  @override
  void dispose() {
    _searchController.dispose();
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestión de Trabajadores',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    
                    // Barra de herramientas y controles superiores
                    _buildToolbar(context),
                    const SizedBox(height: 16),
                    
                    // Tabla de trabajadores
                    Expanded(
                      child: _buildWorkersTable(context),
                    ),
                    const SizedBox(height: 8),
                  ],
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
            DropdownButton<String>(
              value: _selectedDepartmentFilter,
              hint: const Text('Departamento'),
              items: _departmentOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _selectedDepartmentFilter = newValue!;
                  _applyFilters();
                });
              },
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
  
  // Implementación de la tabla de trabajadores
  Widget _buildWorkersTable(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado de la tabla
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Listado de Trabajadores',
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  'Mostrando ${_paginatedWorkers.length} de ${_filteredWorkers.length} trabajadores',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Tabla de trabajadores
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    headingRowColor: MaterialStateProperty.all(
                      theme.colorScheme.surfaceVariant,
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
                          DataCell(Text(worker.id)),
                          DataCell(Text(worker.fullName)),
                          DataCell(Text(worker.email)),
                          DataCell(Text(worker.department)),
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
              ),
            ),
            
            // Controles de paginación
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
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
            ),
          ],
        ),
      ),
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
            _showToggleStatusModal(context, worker);
          },
        ),
        
        // Botón de eliminar
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          tooltip: 'Eliminar',
          onPressed: () {
            _showDeleteWorkerModal(context, worker);
          },
        ),
        
        // Botón de restablecer contraseña
        IconButton(
          icon: const Icon(Icons.key_outlined, size: 20),
          tooltip: 'Restablecer contraseña',
          onPressed: () {
            _showResetPasswordModal(context, worker);
          },
        ),
      ],
    );
  }
  
  // Modal para añadir nuevo trabajador
  void _showAddWorkerModal(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    String selectedDepartment = _departmentOptions[1]; // Primer departamento real (no 'Todos')
    bool generatePassword = true;
    final passwordController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Añadir Nuevo Trabajador'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre
                TextFormField(
                  controller: firstNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el nombre';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Apellido
                TextFormField(
                  controller: lastNameController,
                  decoration: const InputDecoration(
                    labelText: 'Apellido',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el apellido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Correo electrónico
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Correo Electrónico',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el correo electrónico';
                    }
                    if (!value.contains('@')) {
                      return 'Ingrese un correo electrónico válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Departamento
                DropdownButtonFormField<String>(
                  value: selectedDepartment,
                  decoration: const InputDecoration(
                    labelText: 'Departamento',
                    border: OutlineInputBorder(),
                  ),
                  items: _departmentOptions
                      .where((dept) => dept != 'Todos') // Excluir 'Todos' de las opciones
                      .map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    selectedDepartment = newValue!;
                  },
                ),
                const SizedBox(height: 16),
                
                // Opciones de contraseña
                const Text('Contraseña inicial:', style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Generar automáticamente'),
                        value: true,
                        groupValue: generatePassword,
                        onChanged: (value) {
                          setState(() {
                            generatePassword = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Establecer manualmente'),
                        value: false,
                        groupValue: generatePassword,
                        onChanged: (value) {
                          setState(() {
                            generatePassword = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                
                if (!generatePassword)
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (!generatePassword && (value == null || value.isEmpty)) {
                        return 'Por favor ingrese una contraseña';
                      }
                      if (!generatePassword && value!.length < 6) {
                        return 'La contraseña debe tener al menos 6 caracteres';
                      }
                      return null;
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                // Aquí se implementaría la lógica para crear el trabajador
                // Por ahora solo cerramos el diálogo
                Navigator.pop(context);
                
                // Mostrar mensaje de éxito
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Trabajador añadido correctamente')),
                );
              }
            },
            child: const Text('Crear Trabajador'),
          ),
        ],
      ),
    );
  }
  
  // Modal para editar trabajador
  void _showEditWorkerModal(BuildContext context, Worker worker) {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController(text: worker.firstName);
    final lastNameController = TextEditingController(text: worker.lastName);
    final emailController = TextEditingController(text: worker.email);
    String selectedDepartment = worker.department;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar Información de ${worker.fullName}'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre
                TextFormField(
                  controller: firstNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el nombre';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Apellido
                TextFormField(
                  controller: lastNameController,
                  decoration: const InputDecoration(
                    labelText: 'Apellido',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el apellido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Correo electrónico
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Correo Electrónico',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el correo electrónico';
                    }
                    if (!value.contains('@')) {
                      return 'Ingrese un correo electrónico válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Departamento
                DropdownButtonFormField<String>(
                  value: selectedDepartment,
                  decoration: const InputDecoration(
                    labelText: 'Departamento',
                    border: OutlineInputBorder(),
                  ),
                  items: _departmentOptions
                      .where((dept) => dept != 'Todos') // Excluir 'Todos' de las opciones
                      .map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    selectedDepartment = newValue!;
                  },
                ),
                const SizedBox(height: 16),
                
                // Información adicional no editable
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ID: ${worker.id}'),
                      const SizedBox(height: 4),
                      Text('Fecha de Registro: ${DateFormat('dd/MM/yyyy').format(worker.registrationDate)}'),
                      const SizedBox(height: 4),
                      Text('Estado: ${worker.isActive ? "Activo" : "Inactivo"}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                // Aquí se implementaría la lógica para actualizar el trabajador
                // Por ahora solo cerramos el diálogo
                Navigator.pop(context);
                
                // Mostrar mensaje de éxito
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Trabajador actualizado correctamente')),
                );
              }
            },
            child: const Text('Guardar Cambios'),
          ),
        ],
      ),
    );
  }
  
  // Modal para confirmar cambio de estado (activar/desactivar)
  void _showToggleStatusModal(BuildContext context, Worker worker) {
    final bool newStatus = !worker.isActive;
    final String action = newStatus ? 'activar' : 'desactivar';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${newStatus ? "Activar" : "Desactivar"} Cuenta'),
        content: Text(
          '¿Está seguro que desea $action la cuenta de ${worker.fullName}?'
          '${!newStatus ? "\n\nEl trabajador no podrá acceder a la aplicación hasta que se reactive su cuenta." : ""}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              // Aquí se implementaría la lógica para cambiar el estado
              // Por ahora solo cerramos el diálogo
              Navigator.pop(context);
              
              // Mostrar mensaje de éxito
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Cuenta ${newStatus ? "activada" : "desactivada"} correctamente')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('Confirmar ${newStatus ? "Activación" : "Desactivación"}'),
          ),
        ],
      ),
    );
  }
  
  // Modal para confirmar eliminación de trabajador
  void _showDeleteWorkerModal(BuildContext context, Worker worker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Trabajador'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ADVERTENCIA: Esta acción no se puede deshacer.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              '¿Está seguro que desea eliminar permanentemente la cuenta de ${worker.fullName}?\n\n'
              'Todos los datos asociados a este trabajador serán eliminados del sistema.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              // Aquí se implementaría la lógica para eliminar el trabajador
              // Por ahora solo cerramos el diálogo
              Navigator.pop(context);
              
              // Mostrar mensaje de éxito
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Trabajador eliminado correctamente')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar Definitivamente'),
          ),
        ],
      ),
    );
  }
  
  // Modal para confirmar restablecimiento de contraseña
  void _showResetPasswordModal(BuildContext context, Worker worker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restablecer Contraseña'),
        content: Text(
          'Se enviará un enlace de restablecimiento de contraseña al correo electrónico de ${worker.fullName} (${worker.email}).\n\n'
          'El trabajador deberá crear una nueva contraseña siguiendo las instrucciones del correo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              // Aquí se implementaría la lógica para restablecer la contraseña
              // Por ahora solo cerramos el diálogo
              Navigator.pop(context);
              
              // Mostrar mensaje de éxito
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Enlace de restablecimiento enviado correctamente')),
              );
            },
            child: const Text('Confirmar Restablecimiento'),
          ),
        ],
      ),
    );
  }
}
