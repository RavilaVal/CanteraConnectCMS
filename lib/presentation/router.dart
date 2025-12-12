import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:happy_goal_cms/presentation/screens/login/login_screen.dart';
import 'package:happy_goal_cms/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:happy_goal_cms/presentation/screens/mood_analysis/mood_analysis_screen.dart';
import 'package:happy_goal_cms/presentation/screens/announcements/announcements_screen.dart';
import 'package:happy_goal_cms/presentation/screens/admin_management/admin_management_screen.dart';
import 'package:happy_goal_cms/presentation/screens/worker_management/worker_management_wrapper.dart';
import 'package:happy_goal_cms/presentation/screens/vacation_request/vacation_request.dart';
import 'package:happy_goal_cms/presentation/screens/internal_management/internal_management_screen.dart';
import '../data/services/navigation_service.dart';

/// Router configuration for the application
final router = GoRouter(
  navigatorKey: NavigationService.navigatorKey,
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/mood-analysis',
      builder: (context, state) => const MoodAnalysisScreen(),
    ),
    GoRoute(
      path: '/worker-management',
      builder: (context, state) => const WorkerManagementWrapper(),
    ),
    GoRoute(
      path: '/announcements',
      builder: (context, state) => const AnnouncementsScreen(),
    ),
    GoRoute(
      path: '/vacation-requests',
      builder: (context, state) => const VacationRequestScreen(),
    ),
    GoRoute(
      path: '/admin-management',
      builder: (context, state) => const AdminManagementScreen(),
    ),
    GoRoute(
      path: '/internal-management',
      builder: (context, state) => const InternalManagementScreen(),
    ),
    // Additional routes will be added as we develop more screens
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Text('Error: ${state.error}'),
    ),
  ),
);
