import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/app_notice.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notification_repository.dart';

class ReminderSettingsPage extends ConsumerStatefulWidget {
  const ReminderSettingsPage({super.key});

  @override
  ConsumerState<ReminderSettingsPage> createState() =>
      _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends ConsumerState<ReminderSettingsPage> {
  final _titleController = TextEditingController(
    text: 'Pengingat Tenggo aktif',
  );
  final _bodyController = TextEditingController(
    text:
        'Notifikasi berhasil terhubung. Tenggo siap mengingatkan dokumen dan tagihanmu.',
  );
  List<ReminderItem> _upcoming = const [];
  List<NotificationLogItem> _logs = const [];
  bool _loading = true;
  bool _activating = false;
  bool _testing = false;
  String? _error;
  int? _registeredDevices;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = ref.read(authControllerProvider).token;
    if (token == null) return;
    if (mounted) setState(() => _loading = true);
    try {
      final repository = ref.read(notificationRepositoryProvider);
      final result = await Future.wait([
        repository.upcoming(token),
        repository.logs(token),
        repository.deviceStatus(token),
      ]);
      if (!mounted) return;
      setState(() {
        _upcoming = result[0] as List<ReminderItem>;
        _logs = result[1] as List<NotificationLogItem>;
        _registeredDevices = (result[2] as NotificationRegistration).devices;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyError(error);
        _loading = false;
      });
    }
  }

  Future<void> _activate() async {
    final token = ref.read(authControllerProvider).token;
    if (token == null || _activating) return;
    setState(() => _activating = true);
    try {
      final result = await ref
          .read(notificationRepositoryProvider)
          .registerDeviceToken(token);
      if (!mounted) return;
      setState(() {
        _registeredDevices = result.devices;
        _activating = false;
        _error = null;
      });
      showSuccessNotice(
        context,
        'Pengingat aktif di ${result.devices} perangkat.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyError(error);
        _activating = false;
      });
    }
  }

  Future<void> _sendTest() async {
    if (_titleController.text.trim().length < 2 ||
        _bodyController.text.trim().length < 2) {
      setState(() => _error = 'Judul dan isi pengingat wajib diisi.');
      return;
    }
    final token = ref.read(authControllerProvider).token;
    if (token == null || _testing) return;
    setState(() => _testing = true);
    try {
      await ref.read(notificationRepositoryProvider).registerDeviceToken(token);
      final result = await ref
          .read(notificationRepositoryProvider)
          .sendTest(
            token,
            title: _titleController.text,
            body: _bodyController.text,
          );
      if (!mounted) return;
      setState(() {
        _testing = false;
        _error = result.success ? null : result.message;
      });
      if (result.success) {
        showSuccessNotice(context, result.message);
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.notifications_active_rounded),
            title: const Text('Tes berhasil dikirim'),
            content: const Text(
              'Notifikasi sudah dikirim ke perangkat ini. Tarik panel notifikasi Android untuk melihatnya.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _error = _friendlyError(error);
      });
    }
  }

  Future<void> _markDone(ReminderItem reminder) async {
    final token = ref.read(authControllerProvider).token;
    if (token == null) return;
    await ref.read(notificationRepositoryProvider).markDone(token, reminder.id);
    if (!mounted) return;
    showSuccessNotice(context, 'Pengingat ditandai selesai.');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengingat'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          (_registeredDevices ?? 0) == 0
                              ? 'Aktifkan pengingat perangkat'
                              : 'Aktif di $_registeredDevices perangkat',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Setiap perangkat menyimpan tokennya sendiri, jadi satu akun dapat menerima pengingat di beberapa perangkat.',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _activating ? null : _activate,
                    icon: _activating
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.phonelink_ring_rounded),
                    label: const Text('Aktifkan di perangkat ini'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Kirim pengingat tes',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Judul pengingat',
                prefixIcon: Icon(Icons.title_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bodyController,
              minLines: 2,
              maxLines: 4,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Isi pengingat',
                prefixIcon: Icon(Icons.message_outlined),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _testing ? null : _sendTest,
              icon: _testing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: const Text('Kirim tes sekarang'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 26),
            _SectionTitle(title: 'Jadwal mendatang', count: _upcoming.length),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_upcoming.isEmpty)
              const _EmptyReminder(
                text:
                    'Belum ada jadwal. Tambahkan dokumen atau layanan dan pilih waktu pengingat.',
              )
            else
              ..._upcoming.map(
                (reminder) => _ReminderTile(
                  reminder: reminder,
                  onDone: () => _markDone(reminder),
                ),
              ),
            const SizedBox(height: 24),
            _SectionTitle(title: 'Riwayat pengiriman', count: _logs.length),
            const SizedBox(height: 10),
            if (!_loading && _logs.isEmpty)
              const _EmptyReminder(text: 'Belum ada pengingat yang dikirim.')
            else
              ..._logs.take(20).map(_NotificationLogTile.new),
          ],
        ),
      ),
    );
  }

  String _friendlyError(Object error) {
    return error
        .toString()
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Exception: ', '');
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        Text(
          '$count',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({required this.reminder, required this.onDone});
  final ReminderItem reminder;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final format = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.alarm_rounded, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  reminder.body,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 5),
                Text(
                  'Dikirim ${format.format(reminder.remindAt)}',
                  style: TextStyle(color: colors.primary, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tandai selesai',
            onPressed: onDone,
            icon: const Icon(Icons.check_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _NotificationLogTile extends StatelessWidget {
  const _NotificationLogTile(this.log);
  final NotificationLogItem log;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final success = log.status == 'SENT';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        success ? Icons.check_circle_rounded : Icons.error_outline_rounded,
        color: success ? colors.tertiary : colors.error,
      ),
      title: Text(log.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(log.createdAt)} - ${success ? 'Berhasil dikirim' : 'Gagal'}',
      ),
    );
  }
}

class _EmptyReminder extends StatelessWidget {
  const _EmptyReminder({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
    );
  }
}
