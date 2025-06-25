import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dio/dio.dart';
import 'dart:developer' as developer;

import '../../../data/repositories/announcement_repository.dart';
import '../../../domain/entities/announcement.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  late final AnnouncementRepository _announcementRepository;
  
  List<Announcement> _announcements = [];
  bool _isLoading = true;
  String? _errorMessage;
  
  Announcement? _selectedAnnouncement;
  Announcement? _editingAnnouncement;
  
  @override
  void initState() {
    super.initState();
    // Inicializar datos de localización para formateo de fechas en español
    initializeDateFormatting('es', null);
    
    // Initialize repository
    _announcementRepository = AnnouncementRepository();
    
    // Fetch announcements from API
    _fetchAnnouncements();
  }
  
  Future<void> _fetchAnnouncements() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      developer.log('Fetching announcements using repository', name: 'AnnouncementsScreen');
      
      // Use the repository to fetch announcements
      final announcements = await _announcementRepository.getAnnouncements();
      
      setState(() {
        _announcements = announcements;
        _isLoading = false;
      });
      
      developer.log('Successfully loaded ${announcements.length} announcements', name: 'AnnouncementsScreen');
    } catch (e) {
      developer.log('Error fetching announcements: ${e.toString()}', name: 'AnnouncementsScreen', error: e);
      
      String errorMsg = 'Error al cargar los anuncios';
      
      // Handle specific DioException cases
      if (e is DioException) {
        if (e.response != null) {
          errorMsg = 'Error ${e.response?.statusCode}: ${e.response?.statusMessage ?? "Desconocido"}';
          developer.log('Server error response: ${e.response?.data}', name: 'AnnouncementsScreen');
        } else if (e.type == DioExceptionType.connectionTimeout) {
          errorMsg = 'Tiempo de conexión agotado';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMsg = 'Tiempo de respuesta agotado';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMsg = 'Error de conexión. Verifica tu internet';
        }
      }
      
      setState(() {
        _errorMessage = errorMsg;
        _isLoading = false;
      });
    }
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 24),
                    
                    // Announcements list
                    Expanded(
                      child: _isLoading
                          ? _buildLoadingState(context)
                          : _errorMessage != null
                              ? _buildErrorState(context)
                              : _announcements.isEmpty
                                  ? _buildEmptyState(context)
                                  : _buildAnnouncementsList(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Detail view when an announcement is selected
          if (_selectedAnnouncement != null)
            _buildAnnouncementDetailPanel(context),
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
                  onTap: () {
                    context.go('/worker-management');
                  },
                ),
                _buildNavItem(
                  context, 
                  'Tablón de Anuncios', 
                  Icons.announcement_rounded,
                  isSelected: true,
                  onTap: () {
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
          
          // Logout button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: OutlinedButton.icon(
              onPressed: () {
                context.go('/login');
              },
              icon: const Icon(Icons.logout, color: Colors.white70),
              label: Text(
                'Cerrar Sesión',
                style: TextStyle(color: colorScheme.onPrimary.withOpacity(0.9)),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colorScheme.onPrimary.withOpacity(0.3)),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                minimumSize: const Size(double.infinity, 0),
              ),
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected 
                    ? colorScheme.onPrimary
                    : colorScheme.onPrimary.withOpacity(0.7),
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: isSelected 
                        ? colorScheme.onPrimary
                        : colorScheme.onPrimary.withOpacity(0.7),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: colorScheme.onPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Tablón de Anuncios',
          style: theme.textTheme.headlineMedium,
        ),
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _selectedAnnouncement = null;
              _editingAnnouncement = Announcement(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: '',
                content: '',
                publishDate: DateTime.now(),
                imageUrl: null,
              );
            });
            _showAnnouncementFormDialog(context, isCreating: true);
          },
          icon: const Icon(Icons.add),
          label: const Text('Crear Nuevo Anuncio'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Cargando anuncios...'),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: theme.colorScheme.error.withOpacity(0.7),
          ),
          const SizedBox(height: 16),
          Text(
            'Error al cargar los anuncios',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? 'Ocurrió un error inesperado',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _fetchAnnouncements,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.announcement_outlined,
            size: 80,
            color: theme.colorScheme.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No hay anuncios disponibles',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Crea un nuevo anuncio para comenzar',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              _editingAnnouncement = Announcement(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: '',
                content: '',
                publishDate: DateTime.now(),
                imageUrl: null,
              );
              
              _showAnnouncementFormDialog(context, isCreating: true);
            },
            icon: const Icon(Icons.add),
            label: const Text('Crear Anuncio'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementsList(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd MMM yyyy', 'es');
    
    return ListView.builder(
      itemCount: _announcements.length,
      itemBuilder: (context, index) {
        final announcement = _announcements[index];
        final isSelected = _selectedAnnouncement?.id == announcement.id;
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: isSelected ? 4 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSelected
                ? BorderSide(color: theme.colorScheme.primary, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedAnnouncement = announcement;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              announcement.title,
                              style: theme.textTheme.titleLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Publicado el ${dateFormat.format(announcement.publishDate)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            tooltip: 'Editar',
                            onPressed: () {
                              setState(() {
                                _editingAnnouncement = announcement.copy();
                              });
                              _showAnnouncementFormDialog(context, isCreating: false);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            tooltip: 'Eliminar',
                            onPressed: () {
                              _showDeleteConfirmationDialog(context, announcement);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (announcement.imageUrl != null)
                    Container(
                      height: 160,
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          announcement.imageUrl!,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded / 
                                      loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  Text(
                    announcement.content,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedAnnouncement = announcement;
                        });
                      },
                      child: const Text('Leer más'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnnouncementDetailPanel(BuildContext context) {
    final theme = Theme.of(context);
    final announcement = _selectedAnnouncement!;
    final dateFormat = DateFormat('dd MMMM yyyy', 'es');
    
    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with close button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detalle del Anuncio',
                  style: theme.textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() {
                      _selectedAnnouncement = null;
                    });
                  },
                ),
              ],
            ),
          ),
          
          // Announcement content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announcement.title,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Publicado el ${dateFormat.format(announcement.publishDate)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (announcement.imageUrl != null) ...[
                    Container(
                      width: double.infinity,
                      height: 250,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          announcement.imageUrl!,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded / 
                                      loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  Text(
                    announcement.content,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          
          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _editingAnnouncement = announcement.copy();
                    });
                    _showAnnouncementFormDialog(context, isCreating: false);
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    _showDeleteConfirmationDialog(context, announcement);
                  },
                  icon: const Icon(Icons.delete),
                  label: const Text('Eliminar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAnnouncementFormDialog(BuildContext context, {required bool isCreating}) async {
    final theme = Theme.of(context);
    
    // If editing, create a copy of the selected announcement
    if (!isCreating && _selectedAnnouncement != null) {
      _editingAnnouncement = _selectedAnnouncement!.copy();
    }
    
    // Controllers for form fields
    final titleController = TextEditingController(text: _editingAnnouncement?.title ?? '');
    final contentController = TextEditingController(text: _editingAnnouncement?.content ?? '');
    final formKey = GlobalKey<FormState>();
    
    bool isSubmitting = false;
    
    await showDialog(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          title: Text(isCreating ? 'Crear Nuevo Anuncio' : 'Editar Anuncio'),
          content: SizedBox(
            width: 600,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título del Anuncio',
                        hintText: 'Ingrese un título descriptivo',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El título es obligatorio';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: contentController,
                      decoration: const InputDecoration(
                        labelText: 'Contenido del Anuncio',
                        hintText: 'Ingrese el contenido detallado del anuncio',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El contenido es obligatorio';
                        }
                        return null;
                      },
                      maxLines: 8,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isSubmitting ? null : () {
                              // Aquí iría la lógica para seleccionar una imagen
                              // En una implementación real, esto abriría un selector de archivos
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Funcionalidad de carga de imágenes en desarrollo'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.image),
                            label: const Text('Adjuntar Imagen'),
                          ),
                        ),
                        if (_editingAnnouncement?.imageUrl != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            tooltip: 'Eliminar imagen',
                            onPressed: isSubmitting ? null : () {
                              setDialogState(() {
                                if (_editingAnnouncement != null) {
                                  _editingAnnouncement = _editingAnnouncement!.copyWith(imageUrl: null);
                                }
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                    if (_editingAnnouncement?.imageUrl != null) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _editingAnnouncement!.imageUrl!,
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isSubmitting ? null : () async {
                // Validate form
                if (formKey.currentState!.validate()) {
                  final title = titleController.text.trim();
                  final content = contentController.text.trim();
                  
                  // Set submitting state
                  setDialogState(() {
                    isSubmitting = true;
                  });
                  
                  try {
                    if (isCreating) {
                      // Create new announcement using the repository
                      developer.log('Creating new announcement with title: $title', name: 'AnnouncementsScreen');
                      
                      final newAnnouncement = await _announcementRepository.createAnnouncement(
                        title: title,
                        content: content,
                      );
                      
                      developer.log('Successfully created announcement with ID: ${newAnnouncement.id}', name: 'AnnouncementsScreen');
                      
                      // Update the state in the parent widget
                      setState(() {
                        // Add the new announcement to the list
                        _announcements.insert(0, newAnnouncement);
                        _editingAnnouncement = null;
                      });
                      
                      // Close the dialog and show success message
                      Navigator.pop(dialogContext);
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Anuncio creado con éxito'),
                          backgroundColor: theme.colorScheme.primary,
                        ),
                      );
                    } else {
                      // Update existing announcement using the repository
                      if (_editingAnnouncement != null) {
                        developer.log('Updating announcement with ID: ${_editingAnnouncement!.id}', name: 'AnnouncementsScreen');
                        
                        final updatedAnnouncement = await _announcementRepository.updateAnnouncement(
                          id: _editingAnnouncement!.id,
                          title: title,
                          content: content,
                        );
                        
                        developer.log('Successfully updated announcement with ID: ${updatedAnnouncement.id}', name: 'AnnouncementsScreen');
                        
                        setState(() {
                          // Update existing announcement in the list
                          final index = _announcements.indexWhere((a) => a.id == updatedAnnouncement.id);
                          if (index >= 0) {
                            _announcements[index] = updatedAnnouncement;
                          }
                          
                          // Update selected announcement if it's the one being edited
                          if (_selectedAnnouncement?.id == updatedAnnouncement.id) {
                            _selectedAnnouncement = updatedAnnouncement;
                          }
                          
                          _editingAnnouncement = null;
                        });
                        
                        // Close the dialog and show success message
                        Navigator.pop(dialogContext);
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Anuncio actualizado con éxito'),
                            backgroundColor: theme.colorScheme.primary,
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    developer.log('Error saving announcement: ${e.toString()}', name: 'AnnouncementsScreen', error: e);
                    
                    // Reset submitting state
                    setDialogState(() {
                      isSubmitting = false;
                    });
                    
                    // Show error message
                    String errorMsg = 'Error al guardar el anuncio';
                    
                    // Handle specific DioException cases
                    if (e is DioException) {
                      if (e.response != null) {
                        errorMsg = 'Error ${e.response?.statusCode}: ${e.response?.statusMessage ?? "Desconocido"}';
                        developer.log('Server error response: ${e.response?.data}', name: 'AnnouncementsScreen');
                      } else if (e.type == DioExceptionType.connectionTimeout) {
                        errorMsg = 'Tiempo de conexión agotado';
                      } else if (e.type == DioExceptionType.receiveTimeout) {
                        errorMsg = 'Tiempo de respuesta agotado';
                      } else if (e.type == DioExceptionType.connectionError) {
                        errorMsg = 'Error de conexión. Verifica tu internet';
                      }
                    }
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(errorMsg),
                        backgroundColor: theme.colorScheme.error,
                      ),
                    );
                  }
                }
              },
              child: isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(isCreating ? 'Publicar Anuncio' : 'Guardar Cambios'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(BuildContext context, Announcement announcement) async {
    final theme = Theme.of(context);
    bool isDeleting = false;
    
    await showDialog(
      context: context,
      barrierDismissible: !isDeleting,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirmar Eliminación'),
          content: Text('¿Está seguro que desea eliminar el anuncio "${announcement.title}"? Esta acción no se puede deshacer.'),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isDeleting ? null : () async {
                try {
                  // Set deleting state to show loading and disable buttons
                  setDialogState(() {
                    isDeleting = true;
                  });
                  
                  developer.log('Deleting announcement with ID: ${announcement.id}', name: 'AnnouncementsScreen');
                  
                  // Call the repository to delete the announcement
                  final success = await _announcementRepository.deleteAnnouncement(id: announcement.id);
                  
                  if (success) {
                    developer.log('Successfully deleted announcement with ID: ${announcement.id}', name: 'AnnouncementsScreen');
                    
                    // Update the UI
                    setState(() {
                      _announcements.removeWhere((a) => a.id == announcement.id);
                      
                      // Clear selected announcement if it's the one being deleted
                      if (_selectedAnnouncement?.id == announcement.id) {
                        _selectedAnnouncement = null;
                      }
                    });
                    
                    // Close the dialog
                    Navigator.pop(dialogContext);
                    
                    // Show success message
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Anuncio eliminado con éxito'),
                        backgroundColor: theme.colorScheme.primary,
                      ),
                    );
                  } else {
                    // Handle unsuccessful deletion (server returned non-success status)
                    setDialogState(() {
                      isDeleting = false;
                    });
                    
                    Navigator.pop(dialogContext);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('No se pudo eliminar el anuncio'),
                        backgroundColor: theme.colorScheme.error,
                      ),
                    );
                  }
                } catch (e) {
                  developer.log('Error deleting announcement: ${e.toString()}', name: 'AnnouncementsScreen', error: e);
                  
                  // Reset deleting state
                  setDialogState(() {
                    isDeleting = false;
                  });
                  
                  // Show error message
                  String errorMsg = 'Error al eliminar el anuncio';
                  
                  // Handle specific DioException cases
                  if (e is DioException) {
                    if (e.response != null) {
                      errorMsg = 'Error ${e.response?.statusCode}: ${e.response?.statusMessage ?? "Desconocido"}';
                      developer.log('Server error response: ${e.response?.data}', name: 'AnnouncementsScreen');
                    } else if (e.type == DioExceptionType.connectionTimeout) {
                      errorMsg = 'Tiempo de conexión agotado';
                    } else if (e.type == DioExceptionType.receiveTimeout) {
                      errorMsg = 'Tiempo de respuesta agotado';
                    } else if (e.type == DioExceptionType.connectionError) {
                      errorMsg = 'Error de conexión. Verifica tu internet';
                    }
                  }
                  
                  Navigator.pop(dialogContext);
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(errorMsg),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              child: isDeleting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('Eliminar'),
            ),
          ],
        ),
      ),
    );
  }
}

// Announcement class is now imported from domain/entities/announcement.dart
