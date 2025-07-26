import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;

/// Provider for FlutterSecureStorage instance
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

/// Provider to check if user is authenticated (has valid token)
final isAuthenticatedProvider = FutureProvider<bool>((ref) async {
  final secureStorage = ref.watch(secureStorageProvider);
  
  try {
    final token = await secureStorage.read(key: 'auth_token');
    final isAuthenticated = token != null && token.isNotEmpty;
    
    developer.log('Authentication check: ${isAuthenticated ? 'authenticated' : 'not authenticated'}', 
      name: 'AuthProviders');
    
    return isAuthenticated;
  } catch (e) {
    developer.log('Error checking authentication: ${e.toString()}', 
      name: 'AuthProviders', error: e);
    return false;
  }
});

/// Provider to get the current auth token
final authTokenProvider = FutureProvider<String?>((ref) async {
  final secureStorage = ref.watch(secureStorageProvider);
  
  try {
    final token = await secureStorage.read(key: 'auth_token');
    developer.log('Token retrieved: ${token != null ? 'present' : 'null'}', 
      name: 'AuthProviders');
    return token;
  } catch (e) {
    developer.log('Error retrieving token: ${e.toString()}', 
      name: 'AuthProviders', error: e);
    return null;
  }
});

/// Notifier to handle authentication state changes
class AuthNotifier extends StateNotifier<AsyncValue<bool>> {
  AuthNotifier(this.ref) : super(const AsyncValue.loading()) {
    _checkAuthStatus();
  }
  
  final Ref ref;
  
  /// Check current authentication status
  Future<void> _checkAuthStatus() async {
    try {
      final isAuth = await ref.read(isAuthenticatedProvider.future);
      state = AsyncValue.data(isAuth);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }
  
  /// Call this method after successful login to refresh auth state
  Future<void> onLoginSuccess() async {
    developer.log('Login success - invalidating auth providers', name: 'AuthNotifier');
    
    // Invalidate auth-related providers to force refresh
    ref.invalidate(isAuthenticatedProvider);
    ref.invalidate(authTokenProvider);
    
    // Update state to authenticated
    state = const AsyncValue.data(true);
    
    developer.log('Auth providers invalidated and state updated', name: 'AuthNotifier');
  }
  
  /// Call this method after logout or 401 error to clear auth state
  Future<void> onLogout() async {
    developer.log('Logout - clearing auth state', name: 'AuthNotifier');
    
    // Invalidate auth-related providers
    ref.invalidate(isAuthenticatedProvider);
    ref.invalidate(authTokenProvider);
    
    // Update state to not authenticated
    state = const AsyncValue.data(false);
    
    developer.log('Auth state cleared', name: 'AuthNotifier');
  }
}

/// Provider for the AuthNotifier
final authNotifierProvider = StateNotifierProvider<AuthNotifier, AsyncValue<bool>>((ref) {
  return AuthNotifier(ref);
});
