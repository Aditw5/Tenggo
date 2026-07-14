import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_notice.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../documents/data/document_repository.dart';
import '../../subscriptions/data/subscription_repository.dart';
import 'change_password_page.dart';

class SecuritySettingsPage extends ConsumerWidget {
  const SecuritySettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _InfoPanel(
            icon: auth.emailVerified
                ? Icons.verified_user_rounded
                : Icons.gpp_maybe_outlined,
            title: auth.emailVerified
                ? 'Akun terverifikasi'
                : 'Email belum terverifikasi',
            body: auth.emailVerified
                ? 'Identitas email akun telah diverifikasi oleh Firebase Authentication.'
                : 'Verifikasi email diperlukan untuk melindungi akun dan fitur sensitif.',
            color: auth.emailVerified ? colors.tertiary : colors.error,
          ),
          const SizedBox(height: 14),
          ListTile(
            leading: const Icon(Icons.alternate_email_rounded),
            title: const Text('Email akun'),
            subtitle: Text(auth.user?.email ?? auth.profile?.email ?? '-'),
          ),
          ListTile(
            leading: Icon(
              auth.isEmailPasswordUser
                  ? Icons.password_rounded
                  : Icons.account_circle_outlined,
            ),
            title: const Text('Metode login'),
            subtitle: Text(
              auth.isEmailPasswordUser ? 'Email dan password' : 'Google',
            ),
          ),
          if (!auth.emailVerified)
            FilledButton.icon(
              onPressed: auth.loading
                  ? null
                  : () async {
                      await ref
                          .read(authControllerProvider.notifier)
                          .requestEmailOtp();
                      if (context.mounted) {
                        showSuccessNotice(
                          context,
                          'Kode OTP berhasil dikirim.',
                        );
                      }
                    },
              icon: const Icon(Icons.mark_email_unread_outlined),
              label: const Text('Kirim kode OTP'),
            ),
          if (auth.isEmailPasswordUser) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
              ),
              icon: const Icon(Icons.lock_reset_rounded),
              label: const Text('Ubah password'),
            ),
          ],
        ],
      ),
    );
  }
}

class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bahasa')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Bahasa aplikasi',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Card(
            child: RadioGroup<String>(
              groupValue: 'id',
              onChanged: (_) {},
              child: const RadioListTile<String>(
                value: 'id',
                title: Text('Bahasa Indonesia'),
                subtitle: Text('Bahasa utama Tenggo'),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Pilihan bahasa tambahan akan tersedia pada pembaruan berikutnya.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class AboutTenggoPage extends StatelessWidget {
  const AboutTenggoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Tenggo')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Image.asset(
              'assets/Tenggo_icon.png',
              width: 104,
              height: 104,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Tenggo',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          Text(
            'Versi 1.0.0 (1)',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          const _InfoPanel(
            icon: Icons.folder_copy_outlined,
            title: 'Dokumen dan jatuh tempo',
            body: 'Simpan dokumen, scan OCR, dan buat pengingat masa berlaku.',
          ),
          const SizedBox(height: 10),
          const _InfoPanel(
            icon: Icons.subscriptions_outlined,
            title: 'Layanan berbayar',
            body: 'Pantau biaya bulanan dan jadwal tagihan dalam satu tempat.',
          ),
          const SizedBox(height: 10),
          const _InfoPanel(
            icon: Icons.smart_toy_outlined,
            title: 'AI Assistant',
            body: 'Bantu menyusun catatan dan memahami kebutuhan pengingatmu.',
          ),
        ],
      ),
    );
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  static const supportEmail = 'support@tenggo.app';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan & Dukungan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Pertanyaan umum',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          const ExpansionTile(
            title: Text('Mengapa pengingat belum masuk?'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Pastikan izin notifikasi aktif, perangkat memiliki internet, dan jadwal pengingat belum lewat.',
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('Apakah data tersimpan di cloud?'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Data akun tersinkron ke backend Tenggo dan dapat dimuat kembali setelah login.',
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('Bagaimana mencoba OCR?'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Buka Dokumen, pilih tambah, lalu tekan Scan OCR dan pilih Kamera atau Galeri.',
              ),
            ],
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: supportEmail));
              if (context.mounted) {
                showSuccessNotice(context, 'Email dukungan berhasil disalin.');
              }
            },
            icon: const Icon(Icons.content_copy_rounded),
            label: const Text(supportEmail),
          ),
        ],
      ),
    );
  }
}

class BackupCloudPage extends ConsumerStatefulWidget {
  const BackupCloudPage({super.key});

  @override
  ConsumerState<BackupCloudPage> createState() => _BackupCloudPageState();
}

class _BackupCloudPageState extends ConsumerState<BackupCloudPage> {
  bool _syncing = false;

  Future<void> _sync() async {
    setState(() => _syncing = true);
    ref.invalidate(documentsProvider);
    ref.invalidate(subscriptionsProvider);
    ref.invalidate(dashboardSummaryProvider);
    try {
      await Future.wait([
        ref.read(documentsProvider.future),
        ref.read(subscriptionsProvider.future),
        ref.read(dashboardSummaryProvider.future),
      ]);
      if (!mounted) return;
      showSuccessNotice(context, 'Data cloud berhasil disinkronkan.');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup Cloud')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _InfoPanel(
            icon: Icons.cloud_done_rounded,
            title: 'Data tersimpan di cloud',
            body:
                'Dokumen dan layanan pada akun ${auth.user?.email ?? '-'} tersimpan di backend Tenggo.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _syncing ? null : _sync,
            icon: _syncing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
            label: const Text('Sinkronkan sekarang'),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.icon,
    required this.title,
    required this.body,
    this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = color ?? colors.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 28),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
