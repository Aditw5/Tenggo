import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/tenggo_form_widgets.dart';
import '../../../../shared/formatters/rupiah_input_formatter.dart';
import '../../../../shared/widgets/app_notice.dart';
import '../../../ads/data/interstitial_ad_service.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/data/dashboard_repository.dart';
import '../../data/subscription_repository.dart';
import '../../domain/subscription_model.dart';

class SubscriptionFormPage extends ConsumerStatefulWidget {
  const SubscriptionFormPage({super.key, this.subscription});

  final SubscriptionModel? subscription;

  @override
  ConsumerState<SubscriptionFormPage> createState() =>
      _SubscriptionFormPageState();
}

class _SubscriptionFormPageState extends ConsumerState<SubscriptionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _serviceController = TextEditingController();
  final _costController = TextEditingController();
  final _billingController = TextEditingController();
  final _displayDate = DateFormat('dd MMMM yyyy', 'id_ID');
  DateTime? _nextBillingAt;
  String? _category;
  bool _active = true;
  bool _saving = false;
  bool _deleting = false;
  List<int> _reminderDays = [3];

  static const _categories = {
    'Hiburan': Icons.movie_outlined,
    'Musik': Icons.music_note_outlined,
    'Produktivitas': Icons.work_outline_rounded,
    'Cloud': Icons.cloud_outlined,
    'Hosting': Icons.dns_outlined,
    'VPS': Icons.storage_outlined,
    'Internet': Icons.wifi_rounded,
    'Pendidikan': Icons.school_outlined,
    'Keuangan': Icons.account_balance_wallet_outlined,
    'Lainnya': Icons.sell_outlined,
  };

  @override
  void initState() {
    super.initState();
    final subscription = widget.subscription;
    if (subscription != null) {
      _serviceController.text = subscription.serviceName;
      _costController.text = formatRupiahInput(subscription.monthlyCost);
      _category = subscription.category;
      _nextBillingAt = subscription.nextBillingAt;
      _billingController.text = _displayDate.format(subscription.nextBillingAt);
      _active = subscription.status == 'ACTIVE';
      _reminderDays = subscription.reminderDays.isEmpty
          ? [3]
          : [...subscription.reminderDays];
    }
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _costController.dispose();
    _billingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.subscription != null;
    const accent = Color(0xFF079A9A);
    final categoryValues = {
      ..._categories,
      if (_category != null && !_categories.containsKey(_category))
        _category!: Icons.sell_outlined,
    };

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
            children: [
              TenggoFormPageHeader(
                title: isEdit ? 'Edit Layanan' : 'Tambah Layanan',
                subtitle: isEdit
                    ? 'Perbarui biaya dan jadwal tagihan layanan.'
                    : 'Isi informasi layanan yang ingin dipantau.',
              ),
              const SizedBox(height: 24),
              TenggoFormCard(
                child: Column(
                  children: [
                    TenggoFieldLabel(
                      label: 'Nama layanan',
                      child: TextFormField(
                        controller: _serviceController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Contoh: Netflix, Spotify, Hosting',
                          icon: Icons.business_center_outlined,
                          accent: accent,
                        ),
                        validator: _required,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TenggoFieldLabel(
                      label: 'Biaya per bulan',
                      child: TextFormField(
                        controller: _costController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: const [RupiahInputFormatter()],
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Masukkan biaya per bulan',
                          icon: Icons.payments_outlined,
                          accent: accent,
                        ).copyWith(prefixText: 'Rp '),
                        validator: _validateCost,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TenggoFieldLabel(
                      label: 'Tanggal tagihan berikutnya',
                      child: TextFormField(
                        controller: _billingController,
                        readOnly: true,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Pilih tanggal tagihan',
                          icon: Icons.calendar_month_outlined,
                          accent: accent,
                          suffixIcon: const Icon(Icons.event_outlined),
                        ),
                        validator: (_) => _nextBillingAt == null
                            ? 'Tanggal tagihan wajib dipilih'
                            : null,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TenggoFieldLabel(
                      label: 'Kategori',
                      child: DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: tenggoFieldDecoration(
                          context,
                          hint: 'Pilih kategori',
                          icon: Icons.sell_outlined,
                          accent: accent,
                        ),
                        items: categoryValues.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Row(
                                  children: [
                                    Icon(entry.value, size: 19, color: accent),
                                    const SizedBox(width: 9),
                                    Text(entry.key),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Kategori wajib dipilih' : null,
                        onChanged: (value) => setState(() => _category = value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TenggoFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengingat tagihan',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pilih kapan Tenggo mengingatkan sebelum jatuh tempo.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 3, 7].map((day) {
                        final selected = _reminderDays.contains(day);
                        return FilterChip(
                          selected: selected,
                          label: Text('$day hari'),
                          avatar: selected
                              ? const Icon(Icons.check_rounded, size: 17)
                              : null,
                          onSelected: (_) => setState(() {
                            if (selected) {
                              _reminderDays.remove(day);
                            } else {
                              _reminderDays.add(day);
                              _reminderDays.sort();
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TenggoToggleCard(
                icon: Icons.toggle_on_outlined,
                title: 'Status aktif',
                subtitle: 'Layanan akan dipantau setelah disimpan.',
                value: _active,
                accent: accent,
                onChanged: (value) => setState(() => _active = value),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving || _deleting ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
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
                  isEdit ? 'Simpan perubahan' : 'Simpan layanan',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 10),
              if (isEdit)
                OutlinedButton.icon(
                  onPressed: _saving || _deleting ? null : _confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: _deleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline_rounded),
                  label: const Text('Hapus layanan'),
                )
              else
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

  String? _validateCost(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Biaya wajib diisi';
    }
    final amount = double.tryParse(value.replaceAll(RegExp(r'\D'), ''));
    if (amount == null || amount <= 0) {
      return 'Biaya harus lebih dari Rp 0';
    }
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextBillingAt ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2200),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _nextBillingAt = picked;
      _billingController.text = _displayDate.format(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _nextBillingAt == null) {
      return;
    }

    final token = ref.read(authControllerProvider).token;
    if (token == null) {
      return;
    }

    setState(() => _saving = true);
    final body = {
      'serviceName': _serviceController.text.trim(),
      'monthlyCost': parseRupiahInput(_costController.text),
      'nextBillingAt': DateFormat('yyyy-MM-dd').format(_nextBillingAt!),
      'category': _category,
      'status': _active ? 'ACTIVE' : 'INACTIVE',
      'reminderDays': _reminderDays,
    };

    try {
      final repository = ref.read(subscriptionRepositoryProvider);
      final subscription = widget.subscription;
      if (subscription == null) {
        await repository.create(token, body);
        await ref
            .read(interstitialAdServiceProvider)
            .maybeShow(isPremium: ref.read(authControllerProvider).isPremium);
      } else {
        await repository.update(token, subscription.id, body);
      }

      ref.invalidate(subscriptionsProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        final message = subscription == null
            ? 'Layanan berhasil disimpan.'
            : 'Perubahan layanan berhasil disimpan.';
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

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Hapus layanan?'),
        content: const Text(
          'Data layanan dan reminder terkait akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _delete();
    }
  }

  Future<void> _delete() async {
    final token = ref.read(authControllerProvider).token;
    final subscription = widget.subscription;
    if (token == null || subscription == null) {
      return;
    }

    setState(() => _deleting = true);
    try {
      await ref
          .read(subscriptionRepositoryProvider)
          .delete(token, subscription.id);
      ref.invalidate(subscriptionsProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (mounted) {
        Navigator.of(context).pop();
        showSuccessNotice(context, 'Layanan berhasil dihapus.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_friendlyError(error))));
      }
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Free users can track up to 3')) {
      return 'Paket FREE maksimal 3 subscription tracker. Upgrade ke Premium untuk unlimited.';
    }
    return text.replaceFirst('Exception: ', '');
  }
}
