import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;

class SidebarWidget extends StatelessWidget {
  final String currentRoute;
  
  const SidebarWidget({
    super.key,
    required this.currentRoute,
  });
  
  // Secure storage instance for token management
  static const _secureStorage = FlutterSecureStorage();

  @override
  Widget build(BuildContext context) {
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
              style: TextStyle(
                fontFamily: 'Roboto',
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
                  route: '/dashboard',
                ),
                _buildNavItem(
                  context, 
                  'Análisis de Estados de Ánimo', 
                  Icons.analytics_rounded,
                  route: '/mood-analysis',
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Trabajadores', 
                  Icons.people_alt_rounded,
                  route: '/worker-management',
                ),
                _buildNavItem(
                  context, 
                  'Tablón de Anuncios', 
                  Icons.announcement_rounded,
                  route: '/announcements',
                ),
                _buildNavItem(
                  context, 
                  'Solicitudes de Vacaciones', 
                  Icons.beach_access_rounded,
                  route: '/vacation-requests',
                ),
                _buildNavItem(
                  context, 
                  'Vacaciones Aprobadas', 
                  Icons.check_circle_rounded,
                  route: '/vacations',
                ),
                _buildNavItem(
                  context, 
                  'Gestión de Administradores', 
                  Icons.admin_panel_settings_rounded,
                  route: '/admin-management',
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
                  onTap: () => _showLogoutConfirmation(context),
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
    {String? route, VoidCallback? onTap}
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = route != null && currentRoute == route;
    
    return Material(
      color: isSelected 
          ? colorScheme.primaryContainer.withOpacity(0.2) 
          : Colors.transparent,
      child: InkWell(
        onTap: onTap ?? (route != null ? () => context.go(route) : null),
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
                  style: TextStyle(
                    fontFamily: 'Roboto',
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
  
  /// Shows a confirmation dialog for logout
  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        
        return AlertDialog(
          title: Text(
            'Confirmar Cierre de Sesión',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          content: Text(
            '¿Estás seguro de que deseas cerrar sesión? Tendrás que volver a iniciar sesión para acceder al sistema.',
            style: TextStyle(
              fontFamily: 'Roboto',
              color: colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  color: colorScheme.onSurface.withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                _performLogout(context); // Perform logout
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text(
                'Cerrar Sesión',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
  
  /// Performs the actual logout process
  Future<void> _performLogout(BuildContext context) async {
    try {
      developer.log('Starting logout process', name: 'SidebarWidget');
      
      // Clear all stored authentication data
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'token_expires_in');
      await _secureStorage.delete(key: 'token_timestamp');
      
      developer.log('Authentication tokens cleared from secure storage', name: 'SidebarWidget');
      
      // Navigate to login screen and clear navigation history
      if (context.mounted) {
        context.go('/login');
        developer.log('Redirected to login screen with history cleared', name: 'SidebarWidget');
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Sesión cerrada exitosamente',
              style: TextStyle(
                fontFamily: 'Roboto',
              ),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      developer.log('Error during logout: ${e.toString()}', name: 'SidebarWidget', error: e);
      
      // Show error message if something goes wrong
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Error al cerrar sesión. Inténtalo de nuevo.',
              style: TextStyle(
                fontFamily: 'Roboto',
              ),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
