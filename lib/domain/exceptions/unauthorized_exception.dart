/// Custom exception for handling 401 Unauthorized responses
/// 
/// This exception is thrown when the API responds with a 401 status code,
/// indicating that the user's authentication token is invalid or expired.
class UnauthorizedException implements Exception {
  final String message;
  
  const UnauthorizedException([this.message = 'Unauthorized access - authentication required']);
  
  @override
  String toString() => 'UnauthorizedException: $message';
}
