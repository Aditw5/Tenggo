import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/data/dashboard_repository.dart';
import '../../../../shared/widgets/app_notice.dart';
import '../../data/document_repository.dart';
import '../../domain/document_model.dart';
import 'document_form_page.dart';

class DocumentDetailPage extends ConsumerWidget {
  const DocumentDetailPage({super.key, required this.document});

  final DocumentModel document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');
    final token = ref.watch(authControllerProvider).token;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Dokumen'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DocumentFormPage(document: document),
                ),
              );
              ref.invalidate(documentsProvider);
              ref.invalidate(dashboardSummaryProvider);
            },
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline),
            onPressed: token == null
                ? null
                : () async {
                    await ref
                        .read(documentRepositoryProvider)
                        .delete(token, document.id);
                    ref.invalidate(documentsProvider);
                    ref.invalidate(dashboardSummaryProvider);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      showSuccessNotice(context, 'Dokumen berhasil dihapus.');
                    }
                  },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(child: Icon(document.icon)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              document.name,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(document.typeLabel),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  _Row(label: 'Nomor', value: document.documentNumber ?? '-'),
                  _Row(
                    label: 'Tanggal terbit',
                    value: document.issuedAt == null
                        ? '-'
                        : dateFormat.format(document.issuedAt!),
                  ),
                  _Row(
                    label: 'Jatuh tempo',
                    value: dateFormat.format(document.expiresAt),
                  ),
                  _Row(label: 'Status', value: document.status),
                  if (document.notes?.isNotEmpty == true)
                    _Row(label: 'Catatan', value: document.notes!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
