import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../ads/presentation/banner_ad_box.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../documents/presentation/screens/document_form_page.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

const _blue = Color(0xFF315CFF);
const _violet = Color(0xFF8A4DFF);

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final user = ref.watch(authControllerProvider).user;
    final initial = _initialFor(user?.name ?? user?.email ?? 'Tenggo');
    final theme = Theme.of(context);
    final overlay = theme.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: summary.when(
            loading: () => _DashboardShell(
              initial: initial,
              onRefresh: () => ref.invalidate(dashboardSummaryProvider),
              child: const SizedBox(height: 420, child: LoadingView()),
            ),
            error: (error, _) => _DashboardShell(
              initial: initial,
              onRefresh: () => ref.invalidate(dashboardSummaryProvider),
              child: _ErrorPanel(message: error.toString()),
            ),
            data: (data) => RefreshIndicator(
              onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
              child: _DashboardShell(
                initial: initial,
                onRefresh: () => ref.invalidate(dashboardSummaryProvider),
                child: _DashboardContent(data: data),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _initialFor(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'T';
    }
    return trimmed.characters.first.toUpperCase();
  }
}

class _DashboardShell extends StatelessWidget {
  const _DashboardShell({
    required this.initial,
    required this.onRefresh,
    required this.child,
  });

  final String initial;
  final VoidCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dashboard',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Kontrol dokumen dan biaya rutin tanpa kejutan jatuh tempo.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                      height: 1.42,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _CircleAction(
              tooltip: 'Refresh',
              icon: Icons.refresh_rounded,
              onPressed: onRefresh,
            ),
            const SizedBox(width: 12),
            _UserBadge(initial: initial),
          ],
        ),
        const SizedBox(height: 28),
        child,
      ],
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data});

  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.02,
          children: [
            MetricCard(
              title: 'Dokumen aktif',
              value: '${data.totalDocuments}',
              icon: Icons.inventory_2_outlined,
              accent: _blue,
            ),
            MetricCard(
              title: 'Expired 30 hari',
              value: '${data.expiringDocuments}',
              icon: Icons.event_busy_outlined,
              accent: const Color(0xFFE11D48),
            ),
            MetricCard(
              title: 'Langganan aktif',
              value: '${data.activeSubscriptions}',
              icon: Icons.subscriptions_outlined,
              accent: _violet,
            ),
            MetricCard(
              title: 'Biaya bulanan',
              value: currency.format(data.totalMonthlyCost),
              icon: Icons.payments_outlined,
              accent: const Color(0xFF0E9F6E),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _ReminderPanel(
          title: data.nearestReminderTitle ?? 'Belum ada reminder',
          subtitle: data.nearestReminderDate == null
              ? 'Tambahkan dokumen untuk membuat reminder otomatis.'
              : DateFormat(
                  'dd MMM yyyy, HH:mm',
                  'id_ID',
                ).format(data.nearestReminderDate!),
        ),
        const SizedBox(height: 12),
        const BannerAdBox(),
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(icon, color: colors.onSurface, size: 30),
          ),
        ),
      ),
    );
  }
}

class _UserBadge extends StatelessWidget {
  const _UserBadge({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 58,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _blue.withValues(alpha: 0.12),
            _violet.withValues(alpha: 0.26),
          ],
        ),
        border: Border.all(color: colors.surface, width: 2),
        boxShadow: [
          BoxShadow(
            color: _violet.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: colors.primary,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ReminderPanel extends ConsumerWidget {
  const _ReminderPanel({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 164),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.07),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _violet.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: _violet,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 14,
                                  height: 1.28,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DocumentFormPage(),
                      ),
                    );
                    ref.invalidate(dashboardSummaryProvider);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(168, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 8,
                    shadowColor: _blue.withValues(alpha: 0.34),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Tambah dokumen',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const _BellIllustration(),
        ],
      ),
    );
  }
}

class _BellIllustration extends StatelessWidget {
  const _BellIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 6,
            child: Container(
              width: 86,
              height: 22,
              decoration: BoxDecoration(
                color: _violet.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: _violet.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 15,
            right: 6,
            child: Icon(
              Icons.graphic_eq_rounded,
              color: _violet.withValues(alpha: 0.35),
              size: 34,
            ),
          ),
          Transform.rotate(
            angle: -0.18,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFB6C0FF), Color(0xFF5E6BFF)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.28),
                    blurRadius: 20,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: colors.onErrorContainer,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}
