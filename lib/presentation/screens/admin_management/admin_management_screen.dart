import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:developer' as developer;

import '../../../domain/entities/admin.dart';
import '../../../domain/entities/paginated_response.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../domain/exceptions/unauthorized_exception.dart';
import '../../../data/services/navigation_service.dart';
import '../../widgets/sidebar_widget.dart';

// Provider for AdminRepository
final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});

// Provider for admin list with pagination support
final adminsProvider = FutureProvider.family<PaginatedResponse<Admin>, Map<String, dynamic>>((ref, params) async {
  final repository = ref.watch(adminRepositoryProvider);
  final page = params['page'] as int? ?? 1;
  final pageSize = params['pageSize'] as int? ?? 10;
  final query = params['query'] as String?;
  
  try {
    return await repository.getAdmins(page: page, pageSize: pageSize, query: query);
  } on UnauthorizedException catch (e) {
    developer.log('UnauthorizedException caught in adminsProvider: ${e.message}', name: 'AdminManagementScreen');
    
    // Navigate to login screen
    NavigationService.instance.navigateToLogin();
    
    // Return empty response to avoid UI crashes
    return PaginatedResponse<Admin>(
      data: [],
      totalPages: 0,
      totalItems: 0,
      page: 1,
    );
  }
});

class AdminManagementScreen extends ConsumerStatefulWidget {
  const AdminManagementScreen({super.key});

  @override
  ConsumerState<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends ConsumerState<AdminManagementScreen> {
  // Estado para la búsqueda y filtros
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatusFilter = 'Todos';
  
  // Datos de paginación
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  int _totalPages = 1;
  int _totalItems = 0;
  
  // Datos de ejemplo para la tabla
  late List<Admin> _administrators;
  List<Admin> _filteredAdministrators = [];
  
  // Controlar el estado de carga
  bool _isLoading = false;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    // Inicializar la lista de administradores vacía
    _administrators = [];
    // Cargar datos reales de administradores
    _fetchAdmins();
  }
  
  // Método para obtener administradores del repositorio
  Future<void> _fetchAdmins({String? query}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // Usar el provider para obtener los administradores
      final Map<String, dynamic> params = {
        'page': _currentPage,
        'pageSize': _itemsPerPage,
      };
      
      // Agregar query si se proporciona
      if (query != null && query.isNotEmpty) {
        params['query'] = query;
      }
      
      final paginatedData = await ref.read(adminsProvider(params).future);
      
      setState(() {
        _administrators = paginatedData.data;
        _totalPages = paginatedData.totalPages;
        _totalItems = paginatedData.totalItems;
        _currentPage = paginatedData.page;
        _isLoading = false;
        // Aplicar filtros después de cargar los datos
        _applyFilters();
      });
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in _fetchAdmins: ${e.message}', name: 'AdminManagementScreen');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Don't set error state, just let the navigation happen
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al cargar administradores: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
  
  // Método para realizar búsqueda
  void _performSearch() {
    final query = _searchController.text.trim();
    _currentPage = 1; // Reset to first page when searching
    _fetchAdmins(query: query.isNotEmpty ? query : null);
  }
  
  // Método para limpiar búsqueda
  void _clearSearch() {
    _searchController.clear();
    _currentPage = 1; // Reset to first page when clearing
    _fetchAdmins(); // Fetch without query
  }
  
  void _applyFilters() {
    setState(() {
      _filteredAdministrators = _administrators.where((admin) {
        // Filtro de búsqueda por texto
        final searchMatch = _searchController.text.isEmpty ||
            admin.fullName.toLowerCase().contains(_searchController.text.toLowerCase()) ||
            admin.email.toLowerCase().contains(_searchController.text.toLowerCase());
        
        // Filtro por estado
        final statusMatch = _selectedStatusFilter == 'Todos' ||
            (_selectedStatusFilter == 'Activo' && admin.isActive) ||
            (_selectedStatusFilter == 'Inactivo' && !admin.isActive);
        
        return searchMatch && statusMatch;
      }).toList();
    });
  }
  

  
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
  
  // Obtener los administradores para la página actual
  List<Admin> get _paginatedAdministrators {
    // Si estamos usando filtros, paginar localmente
    if (_searchController.text.isNotEmpty || 
        _selectedStatusFilter != 'Todos') {
      final startIndex = (_currentPage - 1) * _itemsPerPage;
      final endIndex = startIndex + _itemsPerPage;
      
      if (startIndex >= _filteredAdministrators.length) {
        return [];
      }
      
      return _filteredAdministrators.sublist(
        startIndex, 
        endIndex > _filteredAdministrators.length 
          ? _filteredAdministrators.length 
          : endIndex
      );
    }
    
    // Si no hay filtros, mostrar los datos de la página actual desde la API
    return _administrators;
  }
  
  // Método para cambiar de página
  void _changePage(int newPage) {
    if (newPage == _currentPage || newPage < 1 || newPage > _totalPages) return;
    
    setState(() {
      _currentPage = newPage;
    });
    
    // Si no hay filtros activos, cargar datos de la nueva página desde la API
    if (_searchController.text.isEmpty && 
        _selectedStatusFilter == 'Todos') {
      _fetchAdmins();
    } else {
      // Si hay filtros, solo aplicamos los filtros a los datos ya cargados
      _applyFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: Row(
        children: [
        // Sidebar navigation
        const SidebarWidget(currentRoute: '/admin-management'),
          
          // Main content area
          Expanded(
            child: Container(
              color: theme.scaffoldBackgroundColor,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Error',
                              style: theme.textTheme.headlineSmall?.copyWith(color: Colors.red),
                            ),
                            const SizedBox(height: 8),
                            Text(_errorMessage!),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _fetchAdmins,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestión de Administradores del Sistema',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    
                    // Toolbar con búsqueda y filtros
                    _buildToolbar(context),
                    const SizedBox(height: 16),
                    
                    // Tabla de administradores
                    Expanded(
                      child: _buildAdministratorsTable(context),
                    ),
                    
                    // Paginación
                    if (_totalPages > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: _buildPaginationSection(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  
  // Construir la barra de herramientas con búsqueda y filtros
  Widget _buildToolbar(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Botón para añadir nuevo administrador
              ElevatedButton.icon(
                onPressed: () => _showAddAdminModal(context),
                icon: const Icon(Icons.add),
                label: const Text('Añadir Nuevo Administrador'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(width: 16),
              
              // Campo de búsqueda
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre o correo...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onSubmitted: (value) => _performSearch(), // Allow search on Enter
                ),
              ),
              const SizedBox(width: 8),
              
              // Botón Buscar
              ElevatedButton.icon(
                onPressed: _performSearch,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Buscar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  foregroundColor: theme.colorScheme.onSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(width: 8),
              
              // Botón Limpiar
              OutlinedButton.icon(
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear, size: 18),
                label: const Text('Limpiar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.primary,
                  side: BorderSide(color: theme.colorScheme.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Filtros
          /* Row(
            children: [
              // Filtro por estado
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  value: _selectedStatusFilter,
                  decoration: InputDecoration(
                    labelText: 'Filtrar por Estado',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  items: _statusOptions.map((status) => DropdownMenuItem(
                    value: status,
                    child: Text(status),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedStatusFilter = value;
                        _applyFilters();
                      });
                    }
                  },
                ),
              ),
            ],
          ), */
        ],
      ),
    );
  }
  
  // Construir la tabla de administradores
  Widget _buildAdministratorsTable(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd/MM/yyyy');
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Encabezado de la tabla
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('Nombre', style: theme.textTheme.titleSmall)),
                Expanded(flex: 3, child: Text('Correo Electrónico', style: theme.textTheme.titleSmall)),
                Expanded(flex: 2, child: Text('Rol', style: theme.textTheme.titleSmall)),
                Expanded(flex: 2, child: Text('Fecha Creación', style: theme.textTheme.titleSmall)),
                Expanded(flex: 1, child: Text('Estado', style: theme.textTheme.titleSmall)),
                Expanded(flex: 2, child: Center(child: Text('Acciones', style: theme.textTheme.titleSmall))),
              ],
            ),
          ),
          
          // Contenido de la tabla
          Expanded(
            child: _paginatedAdministrators.isEmpty
                ? Center(
                    child: Text(
                      'No se encontraron administradores',
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                : ListView.separated(
                    itemCount: _paginatedAdministrators.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final admin = _paginatedAdministrators[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            // Nombre
                            Expanded(
                              flex: 3,
                              child: Text(
                                admin.fullName,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                            
                            // Correo
                            Expanded(
                              flex: 3,
                              child: Text(
                                admin.email,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            
                            // Rol
                            Expanded(
                              flex: 2,
                              child: Text(
                                admin.role,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            
                            // Fecha de creación
                            Expanded(
                              flex: 2,
                              child: Text(
                                dateFormat.format(admin.registrationDate),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            
                            // Estado
                            Expanded(
                              flex: 1,
                              child: _buildStatusBadge(admin.isActive),
                            ),
                            
                            // Acciones
                            Expanded(
                              flex: 2,
                              child: _buildActionButtons(context, admin),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          
          // Controles de paginación
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildPageNumbers(),
          ),
        ],
      ),
    );
  }
  
  // Construir la sección completa de paginación
  Widget _buildPaginationSection() {
    final theme = Theme.of(context);
    
    // Calcular el rango de elementos mostrados
    final startItem = (_currentPage - 1) * _itemsPerPage + 1;
    final endItem = (_currentPage * _itemsPerPage > _totalItems) 
        ? _totalItems 
        : _currentPage * _itemsPerPage;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Información de elementos mostrados
          Text(
            'Mostrando $startItem-$endItem de $_totalItems administradores',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          
          // Controles de paginación
          _buildPageNumbers(),
        ],
      ),
    );
  }

  // Construir los números de página
  Widget _buildPageNumbers() {
    if (_totalPages <= 1) {
      return const SizedBox.shrink();
    }
    
    final theme = Theme.of(context);
    final pageNumbers = <Widget>[];
    
    // Botón anterior
    pageNumbers.add(
      IconButton(
        icon: const Icon(Icons.chevron_left),
        onPressed: _currentPage > 1
          ? () => _changePage(_currentPage - 1)
          : null,
        style: IconButton.styleFrom(
          foregroundColor: _currentPage > 1 
            ? theme.colorScheme.primary 
            : theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
        ),
        tooltip: 'Página anterior',
      ),
    );
    
    // Números de página
    const maxVisiblePages = 5;
    int startPage = 1;
    int endPage = _totalPages;
    
    if (_totalPages > maxVisiblePages) {
      startPage = _currentPage - 2;
      endPage = _currentPage + 2;
      
      if (startPage < 1) {
        startPage = 1;
        endPage = maxVisiblePages;
      } else if (endPage > _totalPages) {
        endPage = _totalPages;
        startPage = _totalPages - maxVisiblePages + 1;
      }
    }
    
    // Primera página si no es visible
    if (startPage > 1) {
      pageNumbers.add(
        TextButton(
          onPressed: () => _changePage(1),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
          ),
          child: const Text('1'),
        ),
      );
      
      if (startPage > 2) {
        pageNumbers.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '...',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
    }
    
    // Páginas visibles
    for (int i = startPage; i <= endPage; i++) {
      pageNumbers.add(
        TextButton(
          onPressed: i != _currentPage
            ? () => _changePage(i)
            : null,
          style: TextButton.styleFrom(
            backgroundColor: i == _currentPage 
              ? theme.colorScheme.primary.withOpacity(0.1) 
              : null,
            foregroundColor: i == _currentPage 
              ? theme.colorScheme.primary 
              : theme.colorScheme.onSurfaceVariant,
            side: i == _currentPage 
              ? BorderSide(color: theme.colorScheme.primary) 
              : null,
          ),
          child: Text('$i'),
        ),
      );
    }
    
    // Última página si no es visible
    if (endPage < _totalPages) {
      if (endPage < _totalPages - 1) {
        pageNumbers.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '...',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      
      pageNumbers.add(
        TextButton(
          onPressed: () => _changePage(_totalPages),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
          ),
          child: Text('$_totalPages'),
        ),
      );
    }
    
    // Botón siguiente
    pageNumbers.add(
      IconButton(
        icon: const Icon(Icons.chevron_right),
        onPressed: _currentPage < _totalPages
          ? () => _changePage(_currentPage + 1)
          : null,
        style: IconButton.styleFrom(
          foregroundColor: _currentPage < _totalPages 
            ? theme.colorScheme.primary 
            : theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
        ),
        tooltip: 'Página siguiente',
      ),
    );
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: pageNumbers,
    );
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
          fontSize: 12,
          color: isActive ? Colors.green.shade800 : Colors.red.shade800,
          fontWeight: FontWeight.bold,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
  
  // Construir los botones de acción para cada fila
  Widget _buildActionButtons(BuildContext context, Admin admin) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Botón de editar
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20),
          tooltip: 'Editar Administrador',
          onPressed: () => _showEditAdminModal(context, admin),
          color: Theme.of(context).colorScheme.primary,
        ),
        
        // Botón de activar/desactivar
        IconButton(
          icon: Icon(
            admin.isActive ? Icons.toggle_on_outlined : Icons.toggle_off_outlined,
            size: 20,
          ),
          tooltip: admin.isActive ? 'Desactivar Cuenta' : 'Activar Cuenta',
          onPressed: () => _showToggleStatusModal(context, admin),
          color: admin.isActive ? Colors.green : Colors.grey,
        ),
        
        // Botón de eliminar
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          tooltip: 'Eliminar Administrador',
          onPressed: () => _showDeleteAdminModal(context, admin),
          color: Colors.red,
        ),
        
        // Botón de cambiar contraseña
        IconButton(
          icon: const Icon(Icons.key_outlined, size: 20),
          tooltip: 'Cambiar Contraseña',
          onPressed: () => _showResetPasswordModal(context, admin),
          color: Theme.of(context).colorScheme.secondary,
        ),
      ],
    );
  }
  
  // Modal para añadir nuevo administrador
  void _showAddAdminModal(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    bool generatePassword = true;
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;
    bool obscurePassword = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Añadir Nuevo Administrador'),
          content: SizedBox(
            width: 500,
            child: Form(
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
                        hintText: 'Ingrese el nombre',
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
                        hintText: 'Ingrese el apellido',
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
                        hintText: 'ejemplo@empresa.com',
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingrese el correo electrónico';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                          return 'Por favor ingrese un correo electrónico válido';
                        }
                        // Verificar si el correo ya existe
                        if (_administrators.any((admin) => admin.email.toLowerCase() == value.toLowerCase())) {
                          return 'Este correo electrónico ya está registrado';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Opciones de contraseña
                    const Text(
                      'Configuración de Contraseña',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    
                    // Opción para generar contraseña automáticamente
                    RadioListTile<bool>(
                      title: const Text('Generar contraseña y enviar por correo'),
                      value: true,
                      groupValue: generatePassword,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            generatePassword = value;
                          });
                        }
                      },
                    ),
                    
                    // Opción para establecer contraseña manualmente
                    RadioListTile<bool>(
                      title: const Text('Establecer contraseña manualmente'),
                      value: false,
                      groupValue: generatePassword,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            generatePassword = value;
                          });
                        }
                      },
                    ),
                    
                    // Campo de contraseña manual (solo visible si se selecciona la opción manual)
                    if (!generatePassword)
                      TextFormField(
                        controller: passwordController,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          hintText: 'Ingrese la contraseña',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword ? Icons.visibility : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                        obscureText: obscurePassword,
                        validator: (value) {
                          if (!generatePassword && (value == null || value.isEmpty)) {
                            return 'Por favor ingrese una contraseña';
                          }
                          if (!generatePassword && value!.length < 8) {
                            return 'La contraseña debe tener al menos 8 caracteres';
                          }
                          return null;
                        },
                      ),
                    
                    // Mostrar mensaje de error si existe
                    if (errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(color: Colors.red.shade200),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 14,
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (formKey.currentState!.validate()) {
                  setState(() {
                    isLoading = true;
                    errorMessage = null;
                  });
                  
                  try {
                    // Obtener el repositorio usando Riverpod
                    final adminRepository = ref.read(adminRepositoryProvider);
                    
                    // Llamar al método addAdmin del repositorio
                    await adminRepository.addAdmin(
                      firstName: firstNameController.text.trim(),
                      lastName: lastNameController.text.trim(),
                      email: emailController.text.trim(),
                      autogeneratePassword: generatePassword,
                      password: generatePassword ? null : passwordController.text.trim(),
                    );
                    
                    // Si llegamos aquí, la operación fue exitosa
                    if (context.mounted) {
                      Navigator.pop(context);
                      
                      // Mostrar mensaje de éxito
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Administrador ${firstNameController.text} creado correctamente'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      
                      // Refrescar la lista de administradores
                      _fetchAdmins();
                    }
                  } on UnauthorizedException catch (e) {
                    developer.log('UnauthorizedException caught in _showAddAdminModal: ${e.message}', name: 'AdminManagementScreen');
                    
                    // Close the modal and navigate to login
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                    NavigationService.instance.navigateToLogin();
                  } catch (e) {
                    // Manejar errores
                    setState(() {
                      isLoading = false;
                      errorMessage = e.toString().replaceAll('Exception: ', '');
                    });
                  }
                }
              },
              child: isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Crear Administrador'),
            ),
          ],
        ),
      ),
    ).then((_) {
      // Limpiar controladores
      firstNameController.dispose();
      lastNameController.dispose();
      emailController.dispose();
      passwordController.dispose();
    });
  }
  
  // Modal para editar administrador existente
  void _showEditAdminModal(BuildContext context, Admin admin) {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController(text: admin.firstName);
    final lastNameController = TextEditingController(text: admin.lastName);
    final emailController = TextEditingController(text: admin.email);
    bool isLoading = false;
    String? errorMessage;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Editar Administrador'),
          content: SizedBox(
            width: 500,
            child: Form(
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
                      hintText: 'Ingrese el nombre',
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
                      hintText: 'Ingrese el apellido',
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
                      hintText: 'ejemplo@empresa.com',
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingrese el correo electrónico';
                      }
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                        return 'Por favor ingrese un correo electrónico válido';
                      }
                      // Verificar si el correo ya existe (excepto el del admin actual)
                      if (_administrators.any((a) => 
                          a.id != admin.id && 
                          a.email.toLowerCase() == value.toLowerCase())) {
                        return 'Este correo electrónico ya está registrado';
                      }
                      return null;
                    },
                  ),
                  
                  // Mostrar mensaje de error si existe
                  if (errorMessage != null)
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        border: Border.all(color: Colors.red.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 14,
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (formKey.currentState!.validate()) {
                  setState(() {
                    isLoading = true;
                    errorMessage = null;
                  });
                  
                  try {
                    // Obtener el repositorio usando Riverpod
                    final adminRepository = ref.read(adminRepositoryProvider);
                    
                    // Determinar el status actual del admin
                    final currentStatus = admin.isActive ? 'active' : 'inactive';
                    
                    // Llamar al método updateAdmin del repositorio
                    await adminRepository.updateAdmin(
                      id: admin.id,
                      firstName: firstNameController.text.trim(),
                      lastName: lastNameController.text.trim(),
                      email: emailController.text.trim(),
                      status: currentStatus,
                    );
                    
                    // Si llegamos aquí, la operación fue exitosa
                    if (context.mounted) {
                      Navigator.pop(context);
                      
                      // Mostrar mensaje de éxito
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Administrador ${firstNameController.text} actualizado correctamente'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      
                      // Refrescar la lista de administradores
                      _fetchAdmins();
                    }
                  } on UnauthorizedException catch (e) {
                    developer.log('UnauthorizedException caught in _showEditAdminModal: ${e.message}', name: 'AdminManagementScreen');
                    
                    // Close the modal and navigate to login
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                    NavigationService.instance.navigateToLogin();
                  } catch (e) {
                    // Manejar errores
                    setState(() {
                      isLoading = false;
                      errorMessage = e.toString().replaceAll('Exception: ', '');
                    });
                  }
                }
              },
              child: isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Guardar Cambios'),
            ),
          ],
        ),
      ),
    ).then((_) {
      // Limpiar controladores
      firstNameController.dispose();
      lastNameController.dispose();
      emailController.dispose();
    });
  }
  
  // Modal para confirmar activación/desactivación de cuenta
  void _showToggleStatusModal(BuildContext context, Admin admin) {
    final bool newStatus = !admin.isActive;
    bool isLoading = false;
    String? errorMessage;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(newStatus ? 'Activar Cuenta' : 'Desactivar Cuenta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Está seguro que desea ${newStatus ? "activar" : "desactivar"} la cuenta de ${admin.fullName}?'
                '${!newStatus ? "\n\nEl administrador no podrá acceder al sistema hasta que se reactive su cuenta." : ""}',
              ),
              
              // Mostrar mensaje de error si existe
              if (errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });
                
                try {
                  // Obtener el repositorio usando Riverpod
                  final adminRepository = ref.read(adminRepositoryProvider);
                  
                  // Determinar el nuevo status
                  final statusValue = newStatus ? 'active' : 'inactive';
                  
                  // Llamar al método updateAdmin del repositorio
                  // Mantener todos los datos iguales excepto el status
                  await adminRepository.updateAdmin(
                    id: admin.id,
                    firstName: admin.firstName,
                    lastName: admin.lastName,
                    email: admin.email,
                    status: statusValue,
                  );
                  
                  // Si llegamos aquí, la operación fue exitosa
                  if (context.mounted) {
                    Navigator.pop(context);
                    
                    // Mostrar mensaje de éxito
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Cuenta ${newStatus ? "activada" : "desactivada"} correctamente'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    
                    // Refrescar la lista de administradores
                    _fetchAdmins();
                  }
                } on UnauthorizedException catch (e) {
                  developer.log('UnauthorizedException caught in _showToggleStatusModal: ${e.message}', name: 'AdminManagementScreen');
                  
                  // Close the modal and navigate to login
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                  NavigationService.instance.navigateToLogin();
                } catch (e) {
                  // Manejar errores
                  setState(() {
                    isLoading = false;
                    errorMessage = e.toString().replaceAll('Exception: ', '');
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: newStatus ? Colors.green : Colors.red,
                foregroundColor: Colors.white,
              ),
              child: isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text('Confirmar ${newStatus ? "Activación" : "Desactivación"}'),
            ),
          ],
        ),
      ),
    );
  }
  
  // Modal para confirmar eliminación de administrador
  void _showDeleteAdminModal(BuildContext context, Admin admin) {
    bool isLoading = false;
    String? errorMessage;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Eliminar Administrador'),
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
                '¿Está seguro que desea eliminar permanentemente la cuenta de ${admin.fullName}?\n\n'
                'Todos los datos asociados a este administrador serán eliminados del sistema.',
              ),
              
              // Mostrar mensaje de error si existe
              if (errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });
                
                try {
                  // Obtener el repositorio usando Riverpod
                  final adminRepository = ref.read(adminRepositoryProvider);
                  
                  // Llamar al método deleteAdmin del repositorio
                  await adminRepository.deleteAdmin(id: admin.id);
                  
                  // Si llegamos aquí, la operación fue exitosa
                  if (context.mounted) {
                    Navigator.pop(context);
                    
                    // Mostrar mensaje de éxito
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Administrador ${admin.fullName} eliminado correctamente'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    
                    // Refrescar la lista de administradores
                    _fetchAdmins();
                  }
                } on UnauthorizedException catch (e) {
                  developer.log('UnauthorizedException caught in _showDeleteAdminModal: ${e.message}', name: 'AdminManagementScreen');
                  
                  // Close the modal and navigate to login
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                  NavigationService.instance.navigateToLogin();
                } catch (e) {
                  // Manejar errores
                  setState(() {
                    isLoading = false;
                    errorMessage = e.toString().replaceAll('Exception: ', '');
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Eliminar Permanentemente'),
            ),
          ],
        ),
      ),
    );
  }

// Modal para restablecer contraseña
void _showResetPasswordModal(BuildContext context, Admin admin) {
  bool generatePassword = true;
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool isLoading = false;
  String? errorMessage;
  bool isPasswordVisible = false;
  
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Cambiar Contraseña'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cambiar la contraseña para ${admin.fullName} (${admin.email})',
              ),
              const SizedBox(height: 16),
            
            // Opciones para cambiar contraseña
            RadioListTile<bool>(
              title: const Text('Generar contraseña y enviar por correo'),
              value: true,
              groupValue: generatePassword,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    generatePassword = value;
                  });
                }
              },
            ),
            
            RadioListTile<bool>(
              title: const Text('Establecer contraseña manualmente'),
              value: false,
              groupValue: generatePassword,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    generatePassword = value;
                  });
                }
              },
            ),
            
            // Campo para contraseña manual
            if (!generatePassword)
              TextFormField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: 'Nueva Contraseña',
                  hintText: 'Ingrese la nueva contraseña',
                  suffixIcon: IconButton(
                    icon: Icon(
                      isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        isPasswordVisible = !isPasswordVisible;
                      });
                    },
                  ),
                ),
                obscureText: !isPasswordVisible,
                validator: (value) {
                  if (!generatePassword && (value == null || value.isEmpty)) {
                    return 'Por favor ingrese una contraseña';
                  }
                  if (!generatePassword && value!.length < 8) {
                    return 'La contraseña debe tener al menos 8 caracteres';
                  }
                  return null;
                },
              ),
              
              // Mostrar mensaje de error si existe
              if (errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: isLoading ? null : () async {
              // Validar formulario si se establece contraseña manualmente
              if (!generatePassword && !formKey.currentState!.validate()) {
                return;
              }
              
              setState(() {
                isLoading = true;
                errorMessage = null;
              });
              
              try {
                // Obtener el repositorio usando Riverpod
                final adminRepository = ref.read(adminRepositoryProvider);
                
                // Llamar al método updateAdminPassword del repositorio
                await adminRepository.updateAdminPassword(
                  id: admin.id,
                  autogeneratePassword: generatePassword,
                  password: generatePassword ? null : passwordController.text.trim(),
                );
                
                // Si llegamos aquí, la operación fue exitosa
                if (context.mounted) {
                  Navigator.pop(context);
                  
                  // Mostrar mensaje de éxito
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(generatePassword 
                        ? 'Se ha enviado un correo con instrucciones para restablecer la contraseña' 
                        : 'La contraseña ha sido cambiada correctamente'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } on UnauthorizedException catch (e) {
                developer.log('UnauthorizedException caught in _showResetPasswordModal: ${e.message}', name: 'AdminManagementScreen');
                
                // Close the modal and navigate to login
                if (context.mounted) {
                  Navigator.pop(context);
                }
                NavigationService.instance.navigateToLogin();
              } catch (e) {
                // Manejar errores
                setState(() {
                  isLoading = false;
                  errorMessage = e.toString().replaceAll('Exception: ', '');
                });
              }
            },
            child: isLoading 
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Cambiar Contraseña'),
          ),
        ],
      ),
    ),
  ).then((_) {
    // Limpiar controlador
    passwordController.dispose();
  });
  }
}
