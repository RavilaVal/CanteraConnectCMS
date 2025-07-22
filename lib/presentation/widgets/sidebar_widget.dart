import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

class SidebarWidget extends StatelessWidget {
  final String currentRoute;
  
  const SidebarWidget({
    super.key,
    required this.currentRoute,
  });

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
                  'Configuración', 
                  Icons.settings_rounded,
                  route: '/settings',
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
                  onTap: () {
                    // TODO: Implementar lógica de cierre de sesión
                  },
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
}
