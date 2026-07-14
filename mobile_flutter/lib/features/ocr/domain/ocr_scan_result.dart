class OcrScanResult {
  const OcrScanResult({
    required this.rawText,
    required this.imagePath,
    this.documentType,
    this.documentNumber,
    this.ownerName,
    this.issuedAt,
    this.expiresAt,
  });

  final String rawText;
  final String imagePath;
  final String? documentType;
  final String? documentNumber;
  final String? ownerName;
  final DateTime? issuedAt;
  final DateTime? expiresAt;

  int get detectedFieldCount => [
    documentType,
    documentNumber,
    ownerName,
    issuedAt,
    expiresAt,
  ].where((value) => value != null).length;

  bool get hasUsefulData => rawText.trim().isNotEmpty && detectedFieldCount > 0;
}
