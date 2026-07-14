import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/billing_repository.dart';

const _blue = Color(0xFF315CFF);
const _violet = Color(0xFF8A4DFF);

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingControllerProvider);
    final auth = ref.watch(authControllerProvider);
    final controller = ref.read(billingControllerProvider.notifier);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Premium'),
        actions: [
          IconButton(
            tooltip: 'Refresh produk',
            onPressed: billing.loading ? null : controller.loadProducts,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _HeroCard(isPremium: auth.isPremium, plan: auth.planLabel),
            const SizedBox(height: 18),
            Row(
              children: const [
                Expanded(
                  child: _ComparisonCard(
                    title: 'FREE',
                    items: [
                      'Maksimal 5 dokumen',
                      'Maksimal 3 subscription tracker',
                      'Menampilkan iklan',
                      'Backup dan OCR terbatas',
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _ComparisonCard(
                    title: 'PREMIUM',
                    highlighted: true,
                    items: [
                      'Dokumen unlimited',
                      'Subscription unlimited',
                      'Tanpa iklan',
                      'Backup cloud & OCR unlimited',
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (billing.loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              _PlanTile(
                title: 'Premium Monthly',
                subtitle: 'Fleksibel, bisa dikelola dari Play Store.',
                price: billing.monthlyProduct?.price ?? 'Belum tersedia',
                icon: Icons.calendar_month_rounded,
                enabled: billing.monthlyProduct != null && !billing.processing,
                onPressed: () =>
                    controller.purchase(AppConfig.premiumMonthlyProductId),
              ),
              const SizedBox(height: 12),
              _PlanTile(
                title: 'Premium Yearly',
                subtitle: 'Semua fitur premium dengan harga lebih hemat.',
                price: billing.yearlyProduct?.price ?? 'Belum tersedia',
                icon: Icons.workspace_premium_rounded,
                enabled: billing.yearlyProduct != null && !billing.processing,
                onPressed: () =>
                    controller.purchase(AppConfig.premiumYearlyProductId),
                highlighted: true,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: billing.processing
                    ? null
                    : controller.restorePurchases,
                icon: const Icon(Icons.restore_rounded),
                label: const Text('Restore Purchase'),
              ),
            ],
            if (billing.processing) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (billing.error != null) ...[
              const SizedBox(height: 14),
              _Notice(message: billing.error!, isError: true),
            ],
            if (billing.message != null) ...[
              const SizedBox(height: 14),
              _Notice(message: billing.message!, isError: false),
            ],
            if (billing.notFoundProductIds.isNotEmpty) ...[
              const SizedBox(height: 14),
              _Notice(
                message:
                    'Product ID belum ditemukan di Play Console: ${billing.notFoundProductIds.join(', ')}',
                isError: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.isPremium, required this.plan});

  final bool isPremium;
  final String plan;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: (isPremium ? _violet : _blue).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPremium
                  ? Icons.workspace_premium_rounded
                  : Icons.lock_open_rounded,
              color: isPremium ? _violet : _blue,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPremium ? 'Tenggo Premium aktif' : 'Upgrade Tenggo Premium',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isPremium
                      ? 'Paket saat ini: $plan'
                      : 'Hilangkan batas dokumen, langganan, iklan, dan OCR.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    required this.title,
    required this.items,
    this.highlighted = false,
  });

  final String title;
  final List<String> items;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 238),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted
              ? _blue.withValues(alpha: 0.34)
              : colors.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: highlighted ? colors.primary : colors.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in items) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  highlighted ? Icons.check_circle : Icons.circle_outlined,
                  size: 17,
                  color: highlighted ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.icon,
    required this.enabled,
    required this.onPressed,
    this.highlighted = false,
  });

  final String title;
  final String subtitle;
  final String price;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted
              ? _violet.withValues(alpha: 0.32)
              : colors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: (highlighted ? _violet : _blue).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: highlighted ? _violet : _blue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: enabled ? onPressed : null,
            child: Text(price),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? Theme.of(context).colorScheme.error : _blue;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
