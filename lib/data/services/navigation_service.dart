import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Service for handling navigation throughout the app
/// 
/// This service provides a way to navigate from anywhere in the app,
/// including from repositories and providers where BuildContext is not available.
class NavigationService {
  static final NavigationService _instance = NavigationService._internal();
  factory NavigationService() => _instance;
  NavigationService._internal();

  static NavigationService get instance => _instance;

  /// Global navigator key to access navigation without BuildContext
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Navigate to login screen and clear navigation stack
  /// 
  /// This method is typically called when a 401 Unauthorized error occurs
  /// to redirect the user back to the login screen. It uses context.go() which
  /// replaces the entire navigation stack, preventing users from navigating
  /// back to authenticated screens using the browser's back button.
  /// 
  /// After successful login, a fresh navigation stack will be created.
  void navigateToLogin() {
    final context = navigatorKey.currentContext;
    if (context != null) {
      // Use context.go() to replace the entire navigation stack
      // This ensures users cannot go back to authenticated screens
      // using browser back button after being logged out due to 401
      context.go('/login');
    }
  }

  /// Navigate to a specific route
  void navigateTo(String route) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      context.go(route);
    }
  }

  /// Replace current route with a new one
  void navigateAndReplace(String route) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      context.pushReplacement(route);
    }
  }
}
