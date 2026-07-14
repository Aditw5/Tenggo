import 'package:flutter_test/flutter_test.dart';
import 'package:tenggo/features/ocr/data/document_ocr_service.dart';

void main() {
  group('DocumentOcrService parser', () {
    test('parses Indonesian driving licence fields', () {
      const text = '''
REPUBLIK INDONESIA
SURAT IZIN MENGEMUDI
SIM A
NAMA: ADIT WIRAN
NO. SIM: 123456789012
DITERBITKAN: 06-02-2022
BERLAKU SAMPAI: 06-02-2027
''';

      final result = DocumentOcrService.parseRecognizedText(text);

      expect(result.documentType, 'SIM');
      expect(result.documentNumber, '123456789012');
      expect(result.ownerName, 'Adit Wiran');
      expect(result.issuedAt, DateTime(2022, 2, 6));
      expect(result.expiresAt, DateTime(2027, 2, 6));
    });

    test('parses passport with named months', () {
      const text = '''
REPUBLIC OF INDONESIA
PASSPORT
Passport No. A1234567
Name: BUDI SANTOSO
Date of Issue 12 JUN 2024
Date of Expiry 12 JUN 2029
''';

      final result = DocumentOcrService.parseRecognizedText(text);

      expect(result.documentType, 'PASSPORT');
      expect(result.documentNumber, 'A1234567');
      expect(result.ownerName, 'Budi Santoso');
      expect(result.issuedAt, DateTime(2024, 6, 12));
      expect(result.expiresAt, DateTime(2029, 6, 12));
    });

    test('does not invent an expiry for lifetime identity cards', () {
      const text = '''
PROVINSI JAWA TENGAH
KARTU TANDA PENDUDUK
NIK: 3374010101900001
Nama: SITI AMINAH
Tempat/Tgl Lahir: SOLO, 01-01-1990
BERLAKU HINGGA: SEUMUR HIDUP
''';

      final result = DocumentOcrService.parseRecognizedText(text);

      expect(result.documentType, 'KTP');
      expect(result.documentNumber, '3374010101900001');
      expect(result.expiresAt, isNull);
    });

    test('does not treat form labels as an owner name', () {
      const text = '''
Tambah Dokumen
Nama dokumen
Photos
Collections
Scan OCR
''';

      final result = DocumentOcrService.parseRecognizedText(text);

      expect(result.ownerName, isNull);
      expect(result.detectedFieldCount, 0);
    });
  });
}
