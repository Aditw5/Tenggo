import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../main.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../monetization/presentation/subscription_screen.dart';
import 'change_password_page.dart';
import 'profile_option_pages.dart';
import 'reminder_settings_page.dart';

const _blue = Color(0xFF315CFF);
const _violet = Color(0xFF8A4DFF);

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final colors = Theme.of(context).colorScheme;
    final user = auth.user;
    final profile = auth.profile;
    final documentCount = summary.maybeWhen(
      data: (data) => data.totalDocuments,
      orElse: () => 0,
    );
    final documentLimit = auth.isPremium ? null : 5;
    final progress = documentLimit == null
        ? 1.0
        : (documentCount / documentLimit).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profil',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Kelola akun dan preferensi kamu',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                _HeaderBell(onPressed: _openReminderSettings),
              ],
            ),
            const SizedBox(height: 24),
            _ProfileHero(
              user: user,
              profile: profile,
              documentCount: documentCount,
              documentLimit: documentLimit,
              progress: progress,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _PromoCard(
                    icon: auth.isPremium
                        ? Icons.verified_rounded
                        : Icons.workspace_premium_rounded,
                    title: auth.isPremium
                        ? 'Premium aktif'
                        : 'Upgrade ke Premium',
                    body: auth.isPremium
                        ? 'Dokumen tanpa batas, bebas iklan, dan OCR unlimited.'
                        : 'Dokumen tanpa batas, backup cloud, OCR otomatis.',
                    color: _violet,
                    onTap: _openBackupCloud,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PromoCard(
                    icon: Icons.cloud_outlined,
                    title: 'Backup Cloud',
                    body: 'Backup terakhir\nBelum ada backup',
                    color: const Color(0xFF4D91FF),
                    onTap: _openSubscriptionScreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Pengaturan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            _SettingsGroup(
              children: [
                _SettingRow(
                  icon: Icons.dark_mode_outlined,
                  title: 'Tema Aplikasi',
                  value: _themeLabel(themeMode),
                  onTap: _showThemePicker,
                ),
                _SettingRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Pengingat',
                  value: 'Atur & tes',
                  onTap: _openReminderSettings,
                ),
                _SettingRow(
                  icon: Icons.workspace_premium_outlined,
                  title: 'Paket Premium',
                  value: auth.planLabel,
                  onTap: _openSubscriptionScreen,
                ),
                if (auth.isEmailPasswordUser)
                  _SettingRow(
                    icon: Icons.password_rounded,
                    title: 'Ubah Password',
                    onTap: _openChangePassword,
                  ),
                _SettingRow(
                  icon: Icons.verified_user_outlined,
                  title: 'Keamanan',
                  value: auth.emailVerified
                      ? 'Terverifikasi'
                      : 'Perlu verifikasi',
                  onTap: _openSecurity,
                ),
                _SettingRow(
                  icon: Icons.language_rounded,
                  title: 'Bahasa',
                  value: 'Bahasa Indonesia',
                  onTap: _openLanguage,
                ),
                _SettingRow(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang Tenggo',
                  onTap: _openAbout,
                ),
                _SettingRow(
                  icon: Icons.support_agent_rounded,
                  title: 'Bantuan & Dukungan',
                  onTap: _openSupport,
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 22),
            _DeleteAccountButton(onPressed: _confirmDeleteAccount),
            const SizedBox(height: 10),
            _LogoutButton(
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
          ],
        ),
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Terang',
      ThemeMode.dark => 'Gelap',
      ThemeMode.system => 'Sistem',
    };
  }

  void _openSubscriptionScreen() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
  }

  void _openChangePassword() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ChangePasswordPage()));
  }

  void _openReminderSettings() => _openPage(const ReminderSettingsPage());
  void _openSecurity() => _openPage(const SecuritySettingsPage());
  void _openLanguage() => _openPage(const LanguageSettingsPage());
  void _openAbout() => _openPage(const AboutTenggoPage());
  void _openSupport() => _openPage(const SupportPage());
  void _openBackupCloud() => _openPage(const BackupCloudPage());

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _confirmDeleteAccount() async {
    final auth = ref.read(authControllerProvider);
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Hapus akun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Akun Firebase dan seluruh data Tenggo akan dihapus permanen.',
            ),
            if (auth.isEmailPasswordUser) ...[
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password akun',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(passwordController.text),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    passwordController.dispose();

    if (password == null) return;

    await ref
        .read(authControllerProvider.notifier)
        .deleteAccount(password: password.isEmpty ? null : password);
    final error = ref.read(authControllerProvider).error;
    if (mounted && error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _showThemePicker() async {
    final current = ref.read(themeModeProvider);
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ThemeOption(
                title: 'Sistem',
                icon: Icons.brightness_auto_outlined,
                selected: current == ThemeMode.system,
                onTap: () => Navigator.of(context).pop(ThemeMode.system),
              ),
              _ThemeOption(
                title: 'Terang',
                icon: Icons.light_mode_outlined,
                selected: current == ThemeMode.light,
                onTap: () => Navigator.of(context).pop(ThemeMode.light),
              ),
              _ThemeOption(
                title: 'Gelap',
                icon: Icons.dark_mode_outlined,
                selected: current == ThemeMode.dark,
                onTap: () => Navigator.of(context).pop(ThemeMode.dark),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null) {
      ref.read(themeModeProvider.notifier).state = selected;
    }
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.user,
    required this.profile,
    required this.documentCount,
    required this.documentLimit,
    required this.progress,
  });

  final AppUser? user;
  final UserProfile? profile;
  final int documentCount;
  final int? documentLimit;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final plan = profile?.planLabel ?? user?.subscriptionPlan ?? 'FREE';
    final name = profile?.displayName ?? user?.name ?? 'Tenggo User';
    final email = profile?.email ?? user?.email ?? '-';
    final initial = _initialFor(name == '-' ? email : name);
    final createdAt = profile?.createdAt ?? user?.createdAt;
    final createdText = createdAt == null
        ? null
        : 'Terdaftar ${DateFormat('dd MMM yyyy', 'id_ID').format(createdAt)}';
    final usageText = documentLimit == null
        ? '$documentCount dokumen'
        : '$documentCount dari $documentLimit dokumen';
    final percentText = documentLimit == null
        ? 'Unlimited'
        : '${(progress * 100).round()}%';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.07),
            blurRadius: 28,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _Avatar(
                initial: initial,
                photoUrl: profile?.photoUrl ?? user?.photoUrl,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _PlanBadge(plan: plan),
                        if (createdText != null)
                          Text(
                            createdText,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: colors.outlineVariant),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paket saat ini',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      plan,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      usageText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              value: progress,
                              backgroundColor: colors.primary.withValues(
                                alpha: 0.12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          percentText,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _initialFor(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'T' : trimmed.characters.first.toUpperCase();
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, required this.photoUrl});

  final String initial;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [_blue, _violet]),
            image: photoUrl == null
                ? null
                : DecorationImage(
                    image: NetworkImage(photoUrl!),
                    fit: BoxFit.cover,
                  ),
          ),
          child: photoUrl == null
              ? Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                )
              : null,
        ),
        Positioned(
          right: -2,
          bottom: 2,
          child: Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Icon(
              Icons.photo_camera_outlined,
              size: 17,
              color: colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanBadge extends StatelessWidget {
  const _PlanBadge({required this.plan});

  final String plan;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        plan,
        style: TextStyle(
          color: colors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 140),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 23),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    this.value,
    this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 64,
              child: Row(
                children: [
                  const SizedBox(width: 17),
                  Icon(icon, color: colors.onSurfaceVariant, size: 24),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 7),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 14),
                ],
              ),
            ),
            if (showDivider)
              Divider(height: 1, indent: 56, color: colors.outlineVariant),
          ],
        ),
      ),
    );
  }
}

class _HeaderBell extends StatelessWidget {
  const _HeaderBell({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Buka pengingat',
          onPressed: onPressed,
          icon: const Icon(Icons.notifications_none_rounded, size: 30),
        ),
        const Positioned(
          right: 10,
          top: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(color: _blue, shape: BoxShape.circle),
            child: SizedBox(width: 9, height: 9),
          ),
        ),
      ],
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.errorContainer,
        foregroundColor: colors.onErrorContainer,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: const Icon(Icons.logout_rounded),
      label: const Text(
        'Keluar',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _DeleteAccountButton extends StatelessWidget {
  const _DeleteAccountButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.error,
        side: BorderSide(color: colors.error.withValues(alpha: 0.5)),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: const Icon(Icons.delete_outline_rounded),
      label: const Text(
        'Hapus akun',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: selected
          ? Icon(Icons.check_rounded, color: colors.primary)
          : null,
      onTap: onTap,
    );
  }
}
