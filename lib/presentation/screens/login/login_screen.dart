import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../../data/providers/auth_providers.dart';
import '../../../data/providers/worker_providers.dart';
import '../../providers/mood_analysis_providers.dart';
import '../../providers/dashboard_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  final _dio = Dio();
  final _secureStorage = const FlutterSecureStorage();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      try {
        final email = _emailController.text.trim();
        final password = _passwordController.text;
        
        // Log the API call attempt
        developer.log('Attempting login for user: $email', name: 'LoginScreen');
        
        // Make the API call to the authentication endpoint
        final response = await _dio.post(
          'https://api-cantera-connect.canteradigital.io/api/Auth/login',
          data: {
            'email': email,
            'password': password,
          },
          options: Options(
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
          ),
        );
        
        // Log the API response
        developer.log('Login API response status: ${response.statusCode}', name: 'LoginScreen');
        developer.log('Login API response data: ${response.data}', name: 'LoginScreen');
        
        // Extract token and expiration from response
        final token = response.data['token'] as String;
        final expiresIn = response.data['expiresIn'] as int;
        
        developer.log('Authentication successful. Token expires in: $expiresIn', name: 'LoginScreen');
        
        // Store the token and expiration in secure storage
        await _secureStorage.write(key: 'auth_token', value: token);
        await _secureStorage.write(key: 'token_expires_in', value: expiresIn.toString());
        await _secureStorage.write(key: 'token_timestamp', value: DateTime.now().millisecondsSinceEpoch.toString());
        
        developer.log('Token stored securely', name: 'LoginScreen');
        
        // Notify auth system of successful login and invalidate providers
        await ref.read(authNotifierProvider.notifier).onLoginSuccess();
        
        // Invalidate all data providers to ensure fresh data with new token
        // Worker providers
        ref.invalidate(workersPaginatedProvider);
        ref.invalidate(workersProvider);
        ref.invalidate(departmentsProvider);
        
        // Dashboard providers
        ref.invalidate(todayTopMoodProvider);
        ref.invalidate(last30DaysMoodProvider);
        ref.invalidate(todayMoodPercentageProvider);
        ref.invalidate(todayUserStatsProvider);
        
        // Mood analysis providers
        ref.invalidate(moodAnalysisProvider);
        ref.invalidate(moodAnalysisRepositoryProvider);
        
        developer.log('All providers invalidated after successful login', name: 'LoginScreen');
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          // Navigate to dashboard after successful login
          context.go('/dashboard');
        }
      } catch (e) {
        // Log the error
        developer.log('Login error: ${e.toString()}', name: 'LoginScreen', error: e);
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          String errorMessage = 'Error al iniciar sesión';
          
          // Handle specific DioException cases
          if (e is DioException) {
            if (e.response != null) {
              // Server responded with an error
              errorMessage = 'Error ${e.response?.statusCode}: ${e.response?.statusMessage ?? "Desconocido"}';
              developer.log('Server error response: ${e.response?.data}', name: 'LoginScreen');
            } else if (e.type == DioExceptionType.connectionTimeout) {
              errorMessage = 'Tiempo de conexión agotado';
            } else if (e.type == DioExceptionType.receiveTimeout) {
              errorMessage = 'Tiempo de respuesta agotado';
            } else if (e.type == DioExceptionType.connectionError) {
              errorMessage = 'Error de conexión. Verifica tu internet';
            }
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Scaffold(
      backgroundColor: colorScheme.surfaceContainer,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 16),
                        // Logo or App Name
                        Image.asset(
                          'assets/images/cantera_logo.png',
                          height: 80,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Sistema de Gestión de Contenidos',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.secondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        // Email Field
                        TextFormField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: 'Correo electrónico',
                            hintText: 'ejemplo@canteradigital.mx',
                            prefixIcon: Icon(Icons.email_outlined, color: colorScheme.primary),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: colorScheme.primary, width: 2),
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa tu correo electrónico';
                            }
                            
                            /* final emailRegex = RegExp(
                              r'^[a-zA-Z0-9._%+-]+@canteradigital\.mx$',
                              caseSensitive: false,
                            );
                            
                            if (!emailRegex.hasMatch(value)) {
                              return 'Por favor ingresa un correo válido de @canteradigital.mx';
                            } */
                            
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // Password Field
                        TextFormField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            hintText: 'Ingresa tu contraseña',
                            prefixIcon: Icon(Icons.lock_outline, color: colorScheme.primary),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword 
                                    ? Icons.visibility_outlined 
                                    : Icons.visibility_off_outlined,
                                color: colorScheme.primary,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: colorScheme.primary, width: 2),
                            ),
                          ),
                          obscureText: _obscurePassword,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa tu contraseña';
                            }
                            if (value.length < 6) {
                              return 'La contraseña debe tener al menos 6 caracteres';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isLoading
                                ? SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: colorScheme.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'Iniciar Sesión',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colorScheme.onPrimary,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Footer
                        Divider(color: colorScheme.primary.withOpacity(0.2)),
                        const SizedBox(height: 8),
                        Text(
                          '© ${DateTime.now().year} CanteraConnect',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
