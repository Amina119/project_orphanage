import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../data/models/admin_models.dart';
import '../data/models/donation_filters.dart';
import '../state/admin_data_providers.dart';
import 'widgets/admin_widgets.dart';

/// /admin/audit-logs (admin role only; the router sends viewers away).
/// Filters by admin and action, in the URL like the donations page.
class AuditLogsPage extends ConsumerWidget {
  const AuditLogsPage({super.key, required this.filters});

  final AuditFilters filters;

  void _apply(BuildContext context, AuditFilters next) {
    final query = next.toQuery();
    context.go(
      Uri(
        path: AppRoutes.adminAuditLogs,
        queryParameters: query.isEmpty ? null : query,
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = auditListProvider(filters);
    final list = ref.watch(provider);
    // Admin emails, to show "who" instead of an id (optional: ids stay
    // visible if this list fails to load).
    final admins = ref.watch(adminsListProvider).valueOrNull ?? const [];
    final emails = {for (final a in admins) a.id: a.email};

    return AdminPage(
      title: AppStrings.adminNavAudit,
      actions: [
        OutlinedButton.icon(
          onPressed: () => ref.invalidate(provider),
          icon: const Icon(Icons.refresh),
          label: const Text(AppStrings.adminRefresh),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminCard(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('admin-${filters.adminId}'),
                    initialValue: filters.adminId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: AppStrings.auditAdmin,
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(child: Text(AppStrings.filterAll)),
                      for (final a in admins)
                        DropdownMenuItem(
                          value: a.id,
                          child: Text(a.email, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (id) => _apply(
                      context,
                      AuditFilters(adminId: id, action: filters.action),
                    ),
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('action-${filters.action}'),
                    initialValue: filters.action,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: AppStrings.auditAction,
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(child: Text(AppStrings.filterAll)),
                      for (final entry in AppStrings.auditActions.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (action) => _apply(
                      context,
                      AuditFilters(adminId: filters.adminId, action: action),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AdminCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AsyncBody<PagedList<AuditEntry>>(
              value: list,
              onRetry: () => ref.invalidate(provider),
              data: (page) => page.items.isEmpty
                  ? const EmptyState()
                  : Column(
                      children: [
                        ResponsiveTable(
                          columns: const [
                            DataColumn(label: Text(AppStrings.colDate)),
                            DataColumn(label: Text(AppStrings.auditAdmin)),
                            DataColumn(label: Text(AppStrings.auditAction)),
                            DataColumn(label: Text(AppStrings.auditTarget)),
                            DataColumn(label: Text(AppStrings.auditIp)),
                          ],
                          rows: [
                            for (final e in page.items)
                              DataRow(
                                cells: [
                                  DataCell(
                                    Text(Formatters.formatDateTime(e.createdAt)),
                                  ),
                                  DataCell(
                                    Text(
                                      e.adminId == null
                                          ? AppStrings.auditSystem
                                          : emails[e.adminId] ?? '#${e.adminId}',
                                    ),
                                  ),
                                  DataCell(Text(e.actionLabel)),
                                  DataCell(Text(e.targetLabel)),
                                  DataCell(Text(e.ipAddress ?? '—')),
                                ],
                              ),
                          ],
                        ),
                        if (page.hasMore)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: LoadMoreButton(
                              isLoading: page.isLoadingMore,
                              error: page.loadMoreError,
                              onPressed: ref.read(provider.notifier).loadMore,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
