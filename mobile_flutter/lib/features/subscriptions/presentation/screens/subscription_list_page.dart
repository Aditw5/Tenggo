import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/tenggo_page_header.dart';
import '../../../dashboard/data/dashboard_repository.dart';
import '../../data/subscription_repository.dart';
import '../../domain/subscription_model.dart';
import 'subscription_form_page.dart';

class SubscriptionListPage extends ConsumerWidget {
  const SubscriptionListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptions = ref.watch(subscriptionsProvider);

    void refresh() {
      ref.invalidate(subscriptionsProvider);
      ref.invalidate(dashboardSummaryProvider);
    }

    Future<void> refreshAsync() async {
      refresh();
      await ref.read(subscriptionsProvider.future);
    }

    Future<void> openForm([SubscriptionModel? subscription]) async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SubscriptionFormPage(subscription: subscription),
        ),
      );
      refresh();
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: subscriptions.when(
          loading: () => _PageShell(
            onRefresh: refresh,
            child: const SizedBox(height: 360, child: LoadingView()),
          ),
          error: (error, _) => _PageShell(
            onRefresh: refresh,
            child: _ErrorPanel(message: error.toString(), onRetry: refresh),
          ),
          data: (items) => RefreshIndicator(
            onRefresh: refreshAsync,
            child: _SubscriptionContent(
              items: items,
              onRefresh: refresh,
              onAdd: () => openForm(),
              onOpen: openForm,
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah langganan',
        shape: const CircleBorder(),
        elevation: 8,
        onPressed: () => openForm(),
        child: const Icon(Icons.add_rounded, size: 32),
      ),
    );
  }
}

class _PageShell extends StatelessWidget {
  const _PageShell({required this.onRefresh, required this.child});

  final VoidCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 104),
      children: [
        TenggoPageHeader(
          title: 'Langganan',
          subtitle: 'Pantau layanan berbayar dan biaya bulananmu dengan rapi.',
          onRefresh: onRefresh,
        ),
        const SizedBox(height: 28),
        child,
      ],
    );
  }
}

class _SubscriptionContent extends StatelessWidget {
  const _SubscriptionContent({
    required this.items,
    required this.onRefresh,
    required this.onAdd,
    required this.onOpen,
  });

  final List<SubscriptionModel> items;
  final VoidCallback onRefresh;
  final VoidCallback onAdd;
  final ValueChanged<SubscriptionModel> onOpen;

  @override
  Widget build(BuildContext context) {
    final active = items
        .where((subscription) => subscription.status == 'ACTIVE')
        .toList();
    final total = active.fold<double>(
      0,
      (value, subscription) => value + subscription.monthlyCost,
    );
    final upcoming = [...active]
      ..sort((a, b) => a.nextBillingAt.compareTo(b.nextBillingAt));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 108),
      children: [
        TenggoPageHeader(
          title: 'Langganan',
          subtitle: 'Pantau layanan berbayar dan biaya bulananmu dengan rapi.',
          onRefresh: onRefresh,
        ),
        const SizedBox(height: 28),
        _SubscriptionSummary(
          monthlyTotal: total,
          activeCount: active.length,
          nearestBilling: upcoming.isEmpty
              ? null
              : upcoming.first.nextBillingAt,
        ),
        const SizedBox(height: 28),
        _SectionHeading(count: items.length),
        const SizedBox(height: 14),
        if (items.isEmpty)
          _EmptySubscriptions(onAdd: onAdd)
        else
          ...items.map(
            (subscription) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SubscriptionTile(
                subscription: subscription,
                onTap: () => onOpen(subscription),
              ),
            ),
          ),
      ],
    );
  }
}

class _SubscriptionSummary extends StatelessWidget {
  const _SubscriptionSummary({
    required this.monthlyTotal,
    required this.activeCount,
    required this.nearestBilling,
  });

  final double monthlyTotal;
  final int activeCount;
  final DateTime? nearestBilling;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final nearest = nearestBilling == null
        ? '-'
        : DateFormat('dd MMM', 'id_ID').format(nearestBilling!);

    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                label: 'Total biaya bulanan',
                value: currency.format(monthlyTotal),
                icon: Icons.account_balance_wallet_outlined,
                accent: colors.primary,
              ),
            ),
            VerticalDivider(color: colors.outlineVariant),
            Expanded(
              child: _SummaryMetric(
                label: 'Langganan aktif',
                value: '$activeCount',
                icon: Icons.sell_outlined,
                accent: const Color(0xFF8A4DFF),
              ),
            ),
            VerticalDivider(color: colors.outlineVariant),
            Expanded(
              child: _SummaryMetric(
                label: 'Tagihan terdekat',
                value: nearest,
                icon: Icons.event_outlined,
                accent: const Color(0xFFF97316),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Spacer(),
          Align(
            alignment: Alignment.bottomRight,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            'Semua Langganan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          '$count langganan',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _EmptySubscriptions extends StatelessWidget {
  const _EmptySubscriptions({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 26),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        children: [
          const _SubscriptionIllustration(),
          const SizedBox(height: 20),
          Text(
            'Belum ada langganan',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Catat layanan berbayar agar biaya bulanan terlihat dan pengingat tagihan tidak terlewat.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              minimumSize: const Size(230, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Tambah langganan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Divider(color: colors.outlineVariant)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Contoh layanan populer',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: Divider(color: colors.outlineVariant)),
            ],
          ),
          const SizedBox(height: 14),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _ServiceExample(
                label: 'Netflix',
                icon: Icons.live_tv,
                color: Color(0xFFE50914),
              ),
              _ServiceExample(
                label: 'Spotify',
                icon: Icons.music_note,
                color: Color(0xFF1DB954),
              ),
              _ServiceExample(
                label: 'Hosting',
                icon: Icons.dns_outlined,
                color: Color(0xFF315CFF),
              ),
              _ServiceExample(
                label: 'VPS',
                icon: Icons.cloud_outlined,
                color: Color(0xFF38A3FF),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubscriptionIllustration extends StatelessWidget {
  const _SubscriptionIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 180,
            height: 118,
            decoration: BoxDecoration(
              color: const Color(0xFF8A4DFF).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(60),
            ),
          ),
          Transform.rotate(
            angle: 0.08,
            child: Container(
              width: 124,
              height: 82,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7B8CFF), Color(0xFFB695FF)],
                ),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6B72FF).withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 3,
            child: Container(
              width: 62,
              height: 84,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.09),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Column(
                children: [
                  Icon(Icons.receipt_long_outlined, color: Color(0xFF8A4DFF)),
                  Spacer(),
                  Text(
                    'Rp',
                    style: TextStyle(
                      color: Color(0xFF315CFF),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 16,
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFF315CFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceExample extends StatelessWidget {
  const _ServiceExample({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  const _SubscriptionTile({required this.subscription, required this.onTap});

  final SubscriptionModel subscription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final date = DateFormat(
      'dd MMM yyyy',
      'id_ID',
    ).format(subscription.nextBillingAt);
    final active = subscription.status == 'ACTIVE';

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.06),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF8A4DFF).withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.subscriptions_outlined,
                  color: Color(0xFF8A4DFF),
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${subscription.category ?? 'Layanan'} - $date',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currency.format(subscription.monthlyCost),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    active ? 'Aktif' : 'Nonaktif',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: active
                          ? const Color(0xFF0E9F6E)
                          : colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.onErrorContainer),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onErrorContainer),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
