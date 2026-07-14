import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/tenggo_page_header.dart';
import '../../../ads/presentation/banner_ad_box.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/data/dashboard_repository.dart';
import '../../data/document_repository.dart';
import '../../domain/document_model.dart';
import 'document_detail_page.dart';
import 'document_form_page.dart';

enum _DocumentFilter { all, dueSoon, safe }

class DocumentListPage extends ConsumerStatefulWidget {
  const DocumentListPage({super.key});

  @override
  ConsumerState<DocumentListPage> createState() => _DocumentListPageState();
}

class _DocumentListPageState extends ConsumerState<DocumentListPage> {
  _DocumentFilter _filter = _DocumentFilter.all;

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(documentsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: documents.when(
          loading: () => _PageShell(
            onRefresh: _refresh,
            child: const SizedBox(height: 360, child: LoadingView()),
          ),
          error: (error, _) => _PageShell(
            onRefresh: _refresh,
            child: _ErrorPanel(message: error.toString(), onRetry: _refresh),
          ),
          data: (items) => RefreshIndicator(
            onRefresh: _refreshAsync,
            child: _DocumentContent(
              items: items,
              filter: _filter,
              onFilterChanged: (value) => setState(() => _filter = value),
              onRefresh: _refresh,
              onOpenDocument: _openDocument,
              onAddDocument: _addDocument,
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah dokumen',
        shape: const CircleBorder(),
        elevation: 8,
        onPressed: _addDocument,
        child: const Icon(Icons.add_rounded, size: 32),
      ),
    );
  }

  void _refresh() {
    ref.invalidate(documentsProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  Future<void> _refreshAsync() async {
    _refresh();
    await ref.read(documentsProvider.future);
  }

  Future<void> _addDocument() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const DocumentFormPage()));
    if (mounted) {
      _refresh();
    }
  }

  Future<void> _openDocument(DocumentModel document) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DocumentDetailPage(document: document)),
    );
    if (mounted) {
      _refresh();
    }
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
          title: 'Dokumen',
          subtitle: 'Kelola dan pantau semua dokumen penting Anda.',
          onRefresh: onRefresh,
        ),
        const SizedBox(height: 28),
        child,
      ],
    );
  }
}

class _DocumentContent extends ConsumerWidget {
  const _DocumentContent({
    required this.items,
    required this.filter,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.onOpenDocument,
    required this.onAddDocument,
  });

  final List<DocumentModel> items;
  final _DocumentFilter filter;
  final ValueChanged<_DocumentFilter> onFilterChanged;
  final VoidCallback onRefresh;
  final ValueChanged<DocumentModel> onOpenDocument;
  final VoidCallback onAddDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(authControllerProvider).isPremium;
    final dueSoon = items.where((item) => item.daysLeft <= 30).toList();
    final safe = items.where((item) => item.daysLeft > 30).toList();
    final visibleItems = switch (filter) {
      _DocumentFilter.all => items,
      _DocumentFilter.dueSoon => dueSoon,
      _DocumentFilter.safe => safe,
    };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 108),
      children: [
        TenggoPageHeader(
          title: 'Dokumen',
          subtitle: 'Kelola dan pantau semua dokumen penting Anda.',
          onRefresh: onRefresh,
        ),
        if (!isPremium) ...[const SizedBox(height: 22), const BannerAdBox()],
        const SizedBox(height: 22),
        _DocumentFilters(
          selected: filter,
          allCount: items.length,
          dueCount: dueSoon.length,
          safeCount: safe.length,
          onChanged: onFilterChanged,
        ),
        const SizedBox(height: 28),
        _SectionHeading(count: visibleItems.length),
        const SizedBox(height: 14),
        if (items.isEmpty)
          _EmptyDocuments(onAdd: onAddDocument)
        else if (visibleItems.isEmpty)
          const _NoFilterResults()
        else
          ...visibleItems.map(
            (document) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DocumentTile(
                document: document,
                onTap: () => onOpenDocument(document),
              ),
            ),
          ),
      ],
    );
  }
}

class _DocumentFilters extends StatelessWidget {
  const _DocumentFilters({
    required this.selected,
    required this.allCount,
    required this.dueCount,
    required this.safeCount,
    required this.onChanged,
  });

  final _DocumentFilter selected;
  final int allCount;
  final int dueCount;
  final int safeCount;
  final ValueChanged<_DocumentFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 68,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surface,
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
          Expanded(
            child: _FilterButton(
              label: 'Semua',
              icon: Icons.description_outlined,
              count: allCount,
              selected: selected == _DocumentFilter.all,
              accent: colors.primary,
              onTap: () => onChanged(_DocumentFilter.all),
            ),
          ),
          Expanded(
            child: _FilterButton(
              label: 'Jatuh tempo',
              icon: Icons.schedule_rounded,
              count: dueCount,
              selected: selected == _DocumentFilter.dueSoon,
              accent: const Color(0xFFF59E0B),
              onTap: () => onChanged(_DocumentFilter.dueSoon),
            ),
          ),
          Expanded(
            child: _FilterButton(
              label: 'Aman',
              icon: Icons.verified_user_outlined,
              count: safeCount,
              selected: selected == _DocumentFilter.safe,
              accent: const Color(0xFF0EAF70),
              onTap: () => onChanged(_DocumentFilter.safe),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final int count;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.10) : null,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? accent : colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    height: 1.05,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.12)
                      : colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? accent : colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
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
            'Semua Dokumen',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          '$count dokumen',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.document, required this.onTap});

  final DocumentModel document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = DateFormat('dd MMM yyyy', 'id_ID').format(document.expiresAt);
    final status = _DocumentStatus.fromDays(document.daysLeft);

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
                  color: colors.primary.withValues(alpha: 0.09),
                  shape: BoxShape.circle,
                ),
                child: Icon(document.icon, color: colors.primary, size: 29),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${document.typeLabel} - Exp $date',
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
              Container(
                constraints: const BoxConstraints(minWidth: 72, minHeight: 42),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: status.color,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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

class _DocumentStatus {
  const _DocumentStatus(this.label, this.color);

  final String label;
  final Color color;

  factory _DocumentStatus.fromDays(int days) {
    if (days < 0) {
      return _DocumentStatus(
        'Lewat ${days.abs()} hari',
        const Color(0xFFE11D48),
      );
    }
    if (days == 0) {
      return const _DocumentStatus('Hari ini', Color(0xFFE11D48));
    }
    if (days <= 30) {
      return _DocumentStatus('$days hari', const Color(0xFFF59E0B));
    }
    return _DocumentStatus('$days hari', const Color(0xFF0E9F6E));
  }
}

class _EmptyDocuments extends StatelessWidget {
  const _EmptyDocuments({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 30),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              color: colors.primary,
              size: 42,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Belum ada dokumen',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tambah dokumen pertama untuk membuat reminder otomatis.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah dokumen'),
          ),
        ],
      ),
    );
  }
}

class _NoFilterResults extends StatelessWidget {
  const _NoFilterResults();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.filter_alt_off_outlined, color: colors.primary, size: 40),
          const SizedBox(height: 12),
          const Text(
            'Tidak ada dokumen pada filter ini.',
            textAlign: TextAlign.center,
          ),
        ],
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
