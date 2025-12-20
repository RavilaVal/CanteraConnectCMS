import '../services/pm_approval_service.dart';
import '../../domain/entities/pm_approval.dart';

class PmApprovalRepository {
  final PmApprovalService _pmApprovalService = PmApprovalService();

  Future<List<PmApproval>> getPmApprovalsByRequestId(String requestId) async {
    try {
      return await _pmApprovalService.getPmApprovalsByRequestId(requestId);
    } catch (e) {
      throw Exception('Error en el repositorio de aprobaciones PM: $e');
    }
  }
}
