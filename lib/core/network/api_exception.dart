/// Normalized API error for UI presentation.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.isPendingApproval = false,
  });

  final String message;
  final int? statusCode;

  /// Machine-readable error code from the API (e.g. `EMPLOYER_LINK_REQUIRED`).
  final String? code;
  final bool isPendingApproval;

  /// Checkout requires linking an employer with an invite code first.
  bool get isEmployerLinkRequired => code == 'EMPLOYER_LINK_REQUIRED';

  @override
  String toString() => message;
}
