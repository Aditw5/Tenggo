import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/tenggo_form_widgets.dart';
import '../../../../shared/widgets/app_notice.dart';
import '../../../ads/data/interstitial_ad_service.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/data/dashboard_repository.dart';
import '../../../monetization/presentation/subscription_screen.dart';
import '../../../ocr/data/document_ocr_service.dart';
import '../../../ocr/domain/ocr_scan_result.dart';
import '../../data/document_repository.dart';
import '../../domain/document_model.dart';

class DocumentFormPage extends ConsumerStatefulWidget {
  const DocumentFormPage({super.key, this.document});

  final DocumentModel? document;

  @override
  ConsumerState<DocumentFormPage> createState() => _DocumentFormPageState();
}

class _DocumentFormPageState extends ConsumerState<DocumentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _notesController = TextEditingController();
  final _issuedAtController = TextEditingController();
  final _expiresAtController = TextEditingController();
  final _displayDate = DateFormat('dd MMMM yyyy', 'id_ID');
  String _type = 'SIM';
  bool _active = true;
  DateTime? _issuedAt;
  DateTime? _expiresAt;
  List<int> _reminderDays = [7, 30];
  bool _saving = false;
  bool _scanning = false;
  OcrScanResult? _lastScan;

  static const _types = {
    'SIM': 'SIM',
    'STNK': 'STNK',
    'PASSPORT': 'Paspor',
    'ATM': 'Kartu ATM',
    'KTP': 'KTP',
    'DOMAIN': 'Domain',
    'HOSTING': 'Hosting',
    'VPS': 'VPS',
    'NETFLIX': 'Netflix',
    'SPOTIFY': 'Spotify',
    'OTHER': 'Lainnya',
  };

  @override
  void initState() {
    super.initState();
    final document = widget.document;
    if (document != null) {
      _nameController.text = document.name;
      _numberController.text = document.documentNumber ?? '';
      _notesController.text = document.notes ?? '';
      _type = document.type;
      _active = document.isActive;
      _issuedAt = document.issuedAt;
      _expiresAt = document.expiresAt;
      if (_issuedAt != null) {
        _issuedAtController.text = _displayDate.format(_issuedAt!);
      }
      _expiresAtController.text = _displayDate.format(document.expiresAt);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _notesController.dispose();
    _issuedAtController.dispose();
    _expiresAtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.document != null;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
            children: [
              TenggoFormPageHeader(
                title: isEdit ? 'Edit Dokumen' : 'Tambah Dokumen',
                subtitle: isEdit
                    ? 'Perbarui data dan jadwal pengingat dokumen.'
                    : 'Simpan dokumen penting dan aktifkan pengingat masa berlaku.',
                trailing: OutlinedButton.icon(
                  onPressed: _scanning ? null : _startOcr,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(112, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: _scanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.document_scanner_outlined, size: 21),
                  label: Text(_scanning ? 'Memindai' : 'Scan OCR'),
                ),
              ),
              if (_scanning) ...[
                const SizedBox(height: 18),
                const LinearProgressIndicator(minHeight: 3),
              ],
              if (_lastScan != null) ...[
                const SizedBox(height: 18),
                _OcrAppliedBanner(result: _lastScan!, onRescan: _startOcr),
              ],
              const SizedBox(height: 24),
              TenggoFormCard(
                child: Column(
                  children: [
                    TenggoFieldLabel(
                      label: 'Nama dokumen',
                      child: TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Contoh: SIM A',
                          icon: Icons.description_outlined,
                        ),
                        validator: _required,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TenggoFieldLabel(
                      label: 'Jenis dokumen',
                      child: DropdownButtonFormField<String>(
                        initialValue: _type,
                        isExpanded: true,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Pilih jenis dokumen',
                          icon: Icons.folder_open_outlined,
                        ),
                        items: _types.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _type = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    TenggoFieldLabel(
                      label: 'Nomor dokumen',
                      child: TextFormField(
                        controller: _numberController,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Masukkan nomor dokumen',
                          icon: Icons.badge_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TenggoFieldLabel(
                      label: 'Tanggal terbit',
                      child: TextFormField(
                        controller: _issuedAtController,
                        readOnly: true,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Pilih tanggal terbit',
                          icon: Icons.calendar_today_outlined,
                          suffixIcon: const Icon(Icons.event_outlined),
                        ),
                        onTap: () => _pickDate(isExpiry: false),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TenggoFieldLabel(
                      label: 'Tanggal expired',
                      child: TextFormField(
                        controller: _expiresAtController,
                        readOnly: true,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Pilih tanggal expired',
                          icon: Icons.event_busy_outlined,
                          suffixIcon: const Icon(Icons.event_outlined),
                        ),
                        validator: (_) => _expiresAt == null
                            ? 'Tanggal expired wajib dipilih'
                            : null,
                        onTap: () => _pickDate(isExpiry: true),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TenggoFieldLabel(
                      label: 'Catatan',
                      child: TextFormField(
                        controller: _notesController,
                        minLines: 3,
                        maxLines: 5,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Tambahkan catatan (opsional)',
                          icon: Icons.notes_rounded,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TenggoToggleCard(
                icon: Icons.toggle_on_outlined,
                title: 'Status aktif',
                subtitle: 'Dokumen akan dipantau dan masuk ke dashboard.',
                value: _active,
                onChanged: (value) => setState(() => _active = value),
              ),
              const SizedBox(height: 18),
              TenggoFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reminder',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pilih waktu pengingat sebelum masa berlaku habis.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 3, 7, 30].map((day) {
                        final selected = _reminderDays.contains(day);
                        return FilterChip(
                          avatar: selected
                              ? const Icon(Icons.check_circle, size: 18)
                              : null,
                          label: Text('$day hari'),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (value) => _toggleReminder(day, value),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isEdit ? 'Simpan perubahan' : 'Simpan dokumen',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }
    return null;
  }

  void _toggleReminder(int day, bool selected) {
    setState(() {
      if (selected) {
        _reminderDays = {..._reminderDays, day}.toList()..sort();
      } else {
        _reminderDays = _reminderDays.where((item) => item != day).toList();
      }
    });
  }

  Future<void> _pickDate({required bool isExpiry}) async {
    final current = isExpiry ? _expiresAt : _issuedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2200),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      if (isExpiry) {
        _expiresAt = picked;
        _expiresAtController.text = _displayDate.format(picked);
      } else {
        _issuedAt = picked;
        _issuedAtController.text = _displayDate.format(picked);
      }
    });
  }

  Future<void> _startOcr() async {
    final auth = ref.read(authControllerProvider);
    final isLocalDev = auth.token?.startsWith('dev:') == true;
    if (!auth.isPremium && !isLocalDev) {
      await _showPremiumRequired();
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _ImageSourceSheet(),
    );
    if (source == null || !mounted) {
      return;
    }

    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 92,
        maxWidth: 2400,
      );
      if (image == null || !mounted) {
        return;
      }

      setState(() => _scanning = true);
      final result = await ref
          .read(documentOcrServiceProvider)
          .scanImage(image.path);
      if (!mounted) {
        return;
      }
      if (result.rawText.isEmpty) {
        throw StateError(
          'Teks tidak terdeteksi. Gunakan foto yang terang dan tidak buram.',
        );
      }

      final useResult = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => _OcrReviewSheet(result: result),
      );
      if (useResult == true && mounted) {
        _applyOcrResult(result);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_friendlyOcrError(error))));
      }
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
      }
    }
  }

  void _applyOcrResult(OcrScanResult result) {
    setState(() {
      _lastScan = result;
      final detectedType = result.documentType;
      if (detectedType != null && _types.containsKey(detectedType)) {
        _type = detectedType;
      }
      if (result.documentNumber != null) {
        _numberController.text = result.documentNumber!;
      }
      if (_nameController.text.trim().isEmpty) {
        final label = _types[detectedType ?? _type] ?? 'Dokumen';
        _nameController.text = result.ownerName == null
            ? label
            : '$label ${result.ownerName}';
      }
      if (result.issuedAt != null) {
        _issuedAt = result.issuedAt;
        _issuedAtController.text = _displayDate.format(result.issuedAt!);
      }
      if (result.expiresAt != null) {
        _expiresAt = result.expiresAt;
        _expiresAtController.text = _displayDate.format(result.expiresAt!);
      }
    });

    if (result.expiresAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tanggal expired belum terdeteksi. Silakan pilih secara manual.',
          ),
        ),
      );
    }
  }

  Future<void> _showPremiumRequired() async {
    final upgrade = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.workspace_premium_rounded),
        title: const Text('OCR tersedia untuk Premium'),
        content: const Text(
          'Upgrade untuk memindai dokumen tanpa batas dan bebas iklan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Lihat Premium'),
          ),
        ],
      ),
    );
    if (upgrade == true && mounted) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
    }
  }

  String _friendlyOcrError(Object error) {
    final message = error.toString().replaceFirst('Bad state: ', '');
    if (message.contains('camera_access_denied')) {
      return 'Izin kamera ditolak. Aktifkan izin kamera dari Pengaturan.';
    }
    if (message.contains('photo_access_denied')) {
      return 'Izin galeri ditolak. Aktifkan izin foto dari Pengaturan.';
    }
    return message.replaceFirst('Exception: ', '');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _expiresAt == null) {
      return;
    }
    if (_issuedAt != null && !_expiresAt!.isAfter(_issuedAt!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal expired harus setelah tanggal terbit.'),
        ),
      );
      return;
    }

    final token = ref.read(authControllerProvider).token;
    if (token == null) {
      return;
    }

    setState(() => _saving = true);
    final body = {
      'name': _nameController.text.trim(),
      'type': _type,
      'documentNumber': _numberController.text.trim().isEmpty
          ? null
          : _numberController.text.trim(),
      'issuedAt': _issuedAt == null
          ? null
          : DateFormat('yyyy-MM-dd').format(_issuedAt!),
      'expiresAt': DateFormat('yyyy-MM-dd').format(_expiresAt!),
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      'status': _active ? 'ACTIVE' : 'INACTIVE',
      'reminderDays': _reminderDays,
    };

    try {
      final repository = ref.read(documentRepositoryProvider);
      final document = widget.document;
      if (document == null) {
        await repository.create(token, body);
        await ref
            .read(interstitialAdServiceProvider)
            .maybeShow(isPremium: ref.read(authControllerProvider).isPremium);
      } else {
        await repository.update(token, document.id, body);
      }

      ref.invalidate(documentsProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        final message = document == null
            ? 'Dokumen berhasil disimpan.'
            : 'Perubahan dokumen berhasil disimpan.';
        setState(() => _saving = false);
        Navigator.of(context).pop();
        showSuccessNotice(context, message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_friendlyError(error))));
      }
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Free users can store up to 5')) {
      return 'Paket FREE maksimal 5 dokumen aktif. Upgrade ke Premium untuk unlimited.';
    }
    return text.replaceFirst('Exception: ', '');
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pilih sumber dokumen',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Pastikan seluruh teks terlihat jelas dan tidak terkena pantulan.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _SourceOption(
                    icon: Icons.photo_camera_outlined,
                    label: 'Kamera',
                    onTap: () => Navigator.of(context).pop(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceOption(
                    icon: Icons.photo_library_outlined,
                    label: 'Galeri',
                    onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(72),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Icon(icon, size: 28),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

class _OcrReviewSheet extends StatelessWidget {
  const _OcrReviewSheet({required this.result});

  final OcrScanResult result;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final date = DateFormat('dd MMM yyyy', 'id_ID');

    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Periksa hasil OCR',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${result.detectedFieldCount} data dikenali. Pastikan hasilnya benar sebelum digunakan.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(result.imagePath),
                  width: double.infinity,
                  height: 150,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 100,
                    color: colors.surfaceContainerHighest,
                    child: const Center(
                      child: Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _DetectedValue(
                    label: 'Jenis',
                    value: result.documentType ?? 'Belum dikenali',
                  ),
                  _DetectedValue(
                    label: 'Nomor',
                    value: result.documentNumber ?? 'Belum dikenali',
                  ),
                  _DetectedValue(
                    label: 'Pemilik',
                    value: result.ownerName ?? 'Belum dikenali',
                  ),
                  _DetectedValue(
                    label: 'Terbit',
                    value: result.issuedAt == null
                        ? 'Belum dikenali'
                        : date.format(result.issuedAt!),
                  ),
                  _DetectedValue(
                    label: 'Expired',
                    value: result.expiresAt == null
                        ? 'Belum dikenali'
                        : date.format(result.expiresAt!),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Teks terbaca',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      result.rawText,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Ambil ulang'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Gunakan hasil'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetectedValue extends StatelessWidget {
  const _DetectedValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _OcrAppliedBanner extends StatelessWidget {
  const _OcrAppliedBanner({required this.result, required this.onRescan});

  final OcrScanResult result;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.primary.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(Icons.document_scanner_rounded, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'OCR mengisi ${result.detectedFieldCount} data. Periksa kembali sebelum disimpan.',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(onPressed: onRescan, child: const Text('Ulangi')),
        ],
      ),
    );
  }
}
