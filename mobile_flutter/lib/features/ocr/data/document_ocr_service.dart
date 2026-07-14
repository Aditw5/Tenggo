import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/ocr_scan_result.dart';

final documentOcrServiceProvider = Provider<DocumentOcrService>((ref) {
  return const DocumentOcrService();
});

class DocumentOcrService {
  const DocumentOcrService();

  Future<OcrScanResult> scanImage(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      return parseRecognizedText(recognized.text, imagePath: imagePath);
    } finally {
      await recognizer.close();
    }
  }

  static OcrScanResult parseRecognizedText(
    String text, {
    String imagePath = '',
  }) {
    final rawText = text.trim();
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final upperText = rawText.toUpperCase();
    final type = _detectType(upperText);
    final dates = _extractDates(rawText);

    DateTime? expiry = _dateNearKeywords(lines, const [
      'BERLAKU SAMPAI',
      'BERLAKU HINGGA',
      'MASA BERLAKU',
      'TANGGAL BERAKHIR',
      'EXPIRY',
      'EXPIRES',
      'EXP DATE',
      'VALID UNTIL',
      'VALID THRU',
    ], preferLatest: true);

    if (type == 'KTP' && upperText.contains('SEUMUR HIDUP')) {
      expiry = null;
    } else {
      expiry ??= dates.isEmpty ? null : dates.last;
    }

    DateTime? issued = _dateNearKeywords(lines, const [
      'TANGGAL TERBIT',
      'DITERBITKAN',
      'DIKELUARKAN',
      'DATE OF ISSUE',
      'ISSUE DATE',
      'ISSUED',
    ], preferLatest: false);

    if (issued == null && expiry != null) {
      final earlierDates = dates
          .where((date) => date.isBefore(expiry!))
          .toList();
      if (earlierDates.isNotEmpty) {
        issued = earlierDates.last;
      }
    }

    return OcrScanResult(
      rawText: rawText,
      imagePath: imagePath,
      documentType: type,
      documentNumber: _extractDocumentNumber(lines, type),
      ownerName: _extractOwnerName(lines),
      issuedAt: issued,
      expiresAt: expiry,
    );
  }

  static String? _detectType(String text) {
    if (RegExp(r'\bSTNK\b|SURAT TANDA NOMOR KENDARAAN').hasMatch(text)) {
      return 'STNK';
    }
    if (RegExp(
      r'\bSIM\b|SURAT IZIN MENGEMUDI|DRIVING LICEN[CS]E',
    ).hasMatch(text)) {
      return 'SIM';
    }
    if (RegExp(r'\bPASPOR\b|\bPASSPORT\b').hasMatch(text)) {
      return 'PASSPORT';
    }
    if (RegExp(r'KARTU TANDA PENDUDUK|\bNIK\b|PROVINSI').hasMatch(text)) {
      return 'KTP';
    }
    if (RegExp(r'VALID THRU|DEBIT|CREDIT CARD').hasMatch(text)) {
      return 'ATM';
    }
    return null;
  }

  static String? _extractDocumentNumber(List<String> lines, String? type) {
    final text = lines.join('\n').toUpperCase();

    if (type == 'KTP') {
      final nik = RegExp(r'\b\d{16}\b').firstMatch(text)?.group(0);
      if (nik != null) {
        return nik;
      }
    }

    if (type == 'PASSPORT') {
      final passport = RegExp(
        r'\b[A-Z][0-9]{7,8}\b',
      ).firstMatch(text)?.group(0);
      if (passport != null) {
        return passport;
      }
    }

    if (type == 'SIM') {
      final sim = RegExp(
        r'(?:NO\.?\s*SIM|NOMOR\s*SIM|NO\.?)\s*[:.-]?\s*([0-9]{8,16})',
      ).firstMatch(text)?.group(1);
      if (sim != null) {
        return sim;
      }
    }

    if (type == 'STNK') {
      final registration = RegExp(
        r'(?:NO\.?\s*REG(?:ISTRASI)?|NOMOR\s*REGISTRASI)\s*[:.-]?\s*([A-Z]{1,2}\s?[0-9]{1,4}\s?[A-Z]{0,3})',
      ).firstMatch(text)?.group(1);
      if (registration != null) {
        return registration.replaceAll(RegExp(r'\s+'), ' ').trim();
      }
    }

    final labeled = RegExp(
      r'(?:NIK|NO\.?\s*(?:DOKUMEN|PASPOR|PASSPORT)|DOCUMENT\s*NO)\s*[:.-]?\s*([A-Z0-9-]{7,20})',
    ).firstMatch(text)?.group(1);
    if (labeled != null) {
      return labeled;
    }

    return RegExp(r'\b[0-9]{8,18}\b').firstMatch(text)?.group(0);
  }

  static String? _extractOwnerName(List<String> lines) {
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      final match = RegExp(
        r'^(?:NAMA|NAME)(?:\s*[:.-]\s*(.*))?$',
        caseSensitive: false,
      ).firstMatch(line);
      if (match == null) {
        continue;
      }

      var candidate = match.group(1)?.trim() ?? '';
      if (candidate.isEmpty && index + 1 < lines.length) {
        candidate = lines[index + 1].trim();
      }
      candidate = candidate.replaceAll(RegExp(r'\s+'), ' ');
      if (candidate.length >= 3 &&
          candidate.length <= 60 &&
          !RegExp(r'\d{4,}').hasMatch(candidate)) {
        return _titleCase(candidate);
      }
    }
    return null;
  }

  static DateTime? _dateNearKeywords(
    List<String> lines,
    List<String> keywords, {
    required bool preferLatest,
  }) {
    for (var index = 0; index < lines.length; index++) {
      final upper = lines[index].toUpperCase();
      if (!keywords.any(upper.contains)) {
        continue;
      }

      final scope = [
        lines[index],
        if (index + 1 < lines.length) lines[index + 1],
      ].join(' ');
      final dates = _extractDates(scope);
      if (dates.isNotEmpty) {
        return preferLatest ? dates.last : dates.first;
      }
    }
    return null;
  }

  static List<DateTime> _extractDates(String text) {
    final dates = <DateTime>{};

    final yearFirst = RegExp(
      r'\b((?:19|20)\d{2})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})\b',
    );
    for (final match in yearFirst.allMatches(text)) {
      _addDate(
        dates,
        int.tryParse(match.group(3)!),
        int.tryParse(match.group(2)!),
        int.tryParse(match.group(1)!),
      );
    }

    final dayFirst = RegExp(
      r'\b(\d{1,2})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*((?:19|20)?\d{2})\b',
    );
    for (final match in dayFirst.allMatches(text)) {
      var year = int.tryParse(match.group(3)!);
      if (year != null && year < 100) {
        year += year >= 70 ? 1900 : 2000;
      }
      _addDate(
        dates,
        int.tryParse(match.group(1)!),
        int.tryParse(match.group(2)!),
        year,
      );
    }

    final monthNames = RegExp(
      r'\b(\d{1,2})\s+(JAN(?:UARI)?|FEB(?:RUARI)?|MAR(?:ET)?|APR(?:IL)?|MEI|MAY|JUN(?:I|E)?|JUL(?:I|Y)?|AGU(?:STUS)?|AUG(?:UST)?|SEP(?:TEMBER)?|OKT(?:OBER)?|OCT(?:OBER)?|NOV(?:EMBER)?|DES(?:EMBER)?|DEC(?:EMBER)?)\s+((?:19|20)\d{2})\b',
      caseSensitive: false,
    );
    for (final match in monthNames.allMatches(text)) {
      _addDate(
        dates,
        int.tryParse(match.group(1)!),
        _monthNumber(match.group(2)!),
        int.tryParse(match.group(3)!),
      );
    }

    final sorted = dates.toList()..sort();
    return sorted;
  }

  static void _addDate(Set<DateTime> dates, int? day, int? month, int? year) {
    if (day == null || month == null || year == null) {
      return;
    }
    if (year < 1900 || year > 2200 || month < 1 || month > 12) {
      return;
    }
    final date = DateTime(year, month, day);
    if (date.year == year && date.month == month && date.day == day) {
      dates.add(date);
    }
  }

  static int? _monthNumber(String value) {
    final normalized = value.toUpperCase();
    if (normalized.startsWith('JAN')) return 1;
    if (normalized.startsWith('FEB')) return 2;
    if (normalized.startsWith('MAR')) return 3;
    if (normalized.startsWith('APR')) return 4;
    if (normalized == 'MEI' || normalized == 'MAY') return 5;
    if (normalized.startsWith('JUN')) return 6;
    if (normalized.startsWith('JUL')) return 7;
    if (normalized.startsWith('AGU') || normalized.startsWith('AUG')) return 8;
    if (normalized.startsWith('SEP')) return 9;
    if (normalized.startsWith('OKT') || normalized.startsWith('OCT')) return 10;
    if (normalized.startsWith('NOV')) return 11;
    if (normalized.startsWith('DES') || normalized.startsWith('DEC')) return 12;
    return null;
  }

  static String _titleCase(String value) {
    return value
        .toLowerCase()
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }
}
