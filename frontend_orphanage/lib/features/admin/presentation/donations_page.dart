import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../donations/data/models/donation.dart';
import '../data/admin_providers.dart';
import '../data/file_download.dart';
import '../data/models/admin_models.dart';
import '../data/models/donation_filters.dart';
import '../state/admin_data_providers.dart';
import 'widgets/admin_widgets.dart';

/// /admin/donations. The filters live in the URL
/// (`?status=confirmed&method=orange...`), so a filtered view can be
/// bookmarked or shared; changing a filter navigates to the new URL.
class DonationsPage extends ConsumerStatefulWidget {
  const DonationsPage({super.key, required this.filters});

  final DonationFilters filters;

  @override
  ConsumerState<DonationsPage> createState() => _DonationsPageState();
}

class _DonationsPageState extends ConsumerState<DonationsPage> {
  bool _exporting = false;

  void _applyFilters(DonationFilters filters) {
    final query = filters.toQuery();
    context.go(
      Uri(
        path: AppRoutes.adminDonations,
        queryParameters: query.isEmpty ? null : query,
      ).toString(),
    );
  }

  Future<void> _export() async {
    final filters = widget.filters;
    if (!filters.hasDateRange) {
      showError(context, AppStrings.exportNeedsDates);
      return;
    }
    if (filters.rangeDays! > 366) {
      showError(context, AppStrings.exportTooLong);
      return;
    }
    setState(() => _exporting = true);
    try {
      final bytes = await ref.read(adminRepositoryProvider).exportCsv(filters);
      final query = filters.toQuery();
      downloadFile(
        bytes,
        'dons_${query['date_from']}_${query['date_to']}.csv',
      );
      if (mounted) showSuccess(context, AppStrings.exportDone);
    } on ApiException catch (e) {
      if (mounted) showError(context, e.message);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = donationsListProvider(widget.filters);
    final list = ref.watch(provider);

    return AdminPage(
      title: AppStrings.adminNavDonations,
      actions: [
        OutlinedButton.icon(
          onPressed: _exporting ? null : _export,
          icon: _exporting
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined),
          label: const Text(AppStrings.exportCsv),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonationFilterBar(filters: widget.filters, onChanged: _applyFilters),
          const SizedBox(height: 16),
          AdminCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AsyncBody<PagedList<AdminDonation>>(
              value: list,
              onRetry: () => ref.invalidate(provider),
              data: (page) => page.items.isEmpty
                  ? const EmptyState()
                  : Column(
                      children: [
                        DonationsTable(
                          donations: page.items,
                          onTap: (d) => showDialog<void>(
                            context: context,
                            builder: (_) => DonationDetailsDialog(
                              donationId: d.id,
                              filters: widget.filters,
                            ),
                          ),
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

// ---- Filters ---------------------------------------------------------------

class DonationFilterBar extends StatefulWidget {
  const DonationFilterBar({
    super.key,
    required this.filters,
    required this.onChanged,
  });

  final DonationFilters filters;
  final ValueChanged<DonationFilters> onChanged;

  @override
  State<DonationFilterBar> createState() => _DonationFilterBarState();
}

class _DonationFilterBarState extends State<DonationFilterBar> {
  late final _reference = TextEditingController();
  late final _min = TextEditingController();
  late final _max = TextEditingController();

  static final _rangeFormat = DateFormat('d MMM y', 'fr_FR');

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  @override
  void didUpdateWidget(covariant DonationFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filters != widget.filters) _syncFields();
  }

  /// The URL is the source of truth: fields follow it (back button,
  /// "Réinitialiser", bookmarked link).
  void _syncFields() {
    final f = widget.filters;
    _reference.text = f.reference ?? '';
    _min.text = f.minAmount?.toString() ?? '';
    _max.text = f.maxAmount?.toString() ?? '';
  }

  @override
  void dispose() {
    _reference.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply({
    DateTimeRange? range,
    bool clearRange = false,
    DonationStatus? status,
    bool setStatus = false,
    PaymentMethod? method,
    bool setMethod = false,
  }) {
    final f = widget.filters;
    final reference = _reference.text.trim();
    widget.onChanged(
      DonationFilters(
        dateFrom: clearRange ? null : (range?.start ?? f.dateFrom),
        dateTo: clearRange ? null : (range?.end ?? f.dateTo),
        status: setStatus ? status : f.status,
        method: setMethod ? method : f.method,
        reference: reference.isEmpty ? null : reference,
        minAmount: int.tryParse(_min.text),
        maxAmount: int.tryParse(_max.text),
      ),
    );
  }

  Future<void> _pickRange() async {
    final f = widget.filters;
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: f.hasDateRange
          ? DateTimeRange(start: f.dateFrom!, end: f.dateTo!)
          : null,
      helpText: AppStrings.filterDates,
    );
    if (range != null) _apply(range: range);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filters;
    final rangeLabel = f.hasDateRange
        ? '${_rangeFormat.format(f.dateFrom!)} – ${_rangeFormat.format(f.dateTo!)}'
        : AppStrings.filterDates;

    Widget box(double width, Widget child) =>
        SizedBox(width: width, child: child);
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return AdminCard(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range_outlined),
            label: Text(rangeLabel),
          ),
          if (f.dateFrom != null || f.dateTo != null)
            IconButton(
              tooltip: AppStrings.filterReset,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => _apply(clearRange: true),
            ),
          box(
            170,
            DropdownButtonFormField<DonationStatus?>(
              initialValue: f.status,
              isExpanded: true,
              key: ValueKey('status-${f.status}'),
              decoration: const InputDecoration(
                labelText: AppStrings.filterStatus,
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(child: Text(AppStrings.filterAll)),
                for (final s in DonationStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (s) => _apply(status: s, setStatus: true),
            ),
          ),
          box(
            200,
            DropdownButtonFormField<PaymentMethod?>(
              initialValue: f.method,
              isExpanded: true,
              key: ValueKey('method-${f.method}'),
              decoration: const InputDecoration(
                labelText: AppStrings.filterMethod,
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(child: Text(AppStrings.filterAll)),
                for (final m in PaymentMethod.values)
                  DropdownMenuItem(value: m, child: Text(m.label)),
              ],
              onChanged: (m) => _apply(method: m, setMethod: true),
            ),
          ),
          box(
            200,
            TextField(
              controller: _reference,
              decoration: const InputDecoration(
                labelText: AppStrings.filterReference,
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
              ),
              onSubmitted: (_) => _apply(),
            ),
          ),
          box(
            130,
            TextField(
              controller: _min,
              inputFormatters: digits,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: AppStrings.filterMinAmount,
                isDense: true,
              ),
              onSubmitted: (_) => _apply(),
            ),
          ),
          box(
            130,
            TextField(
              controller: _max,
              inputFormatters: digits,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: AppStrings.filterMaxAmount,
                isDense: true,
              ),
              onSubmitted: (_) => _apply(),
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.brown),
            onPressed: _apply,
            icon: const Icon(Icons.filter_alt_outlined, size: 18),
            label: const Text(AppStrings.filterApply),
          ),
          TextButton(
            onPressed: f.isEmpty && _reference.text.isEmpty
                ? null
                : () => widget.onChanged(const DonationFilters()),
            child: const Text(AppStrings.filterReset),
          ),
        ],
      ),
    );
  }
}

// ---- Table -------------------------------------------------------------------

class DonationsTable extends StatelessWidget {
  const DonationsTable({
    super.key,
    required this.donations,
    required this.onTap,
  });

  final List<AdminDonation> donations;
  final ValueChanged<AdminDonation> onTap;

  @override
  Widget build(BuildContext context) {
    return ResponsiveTable(
      minWidth: 900,
      columns: const [
        DataColumn(label: Text(AppStrings.colDate)),
        DataColumn(label: Text(AppStrings.colReference)),
        DataColumn(label: Text(AppStrings.colName)),
        DataColumn(label: Text(AppStrings.colAmount), numeric: true),
        DataColumn(label: Text(AppStrings.colMethod)),
        DataColumn(label: Text(AppStrings.colStatus)),
        DataColumn(label: Text(AppStrings.colPhone)),
      ],
      rows: [
        for (final d in donations)
          DataRow(
            onSelectChanged: (_) => onTap(d),
            cells: [
              DataCell(Text(Formatters.formatDateTime(d.createdAt))),
              DataCell(SelectableText(d.reference)),
              DataCell(NameWithBadges(d)),
              DataCell(
                Text(
                  formatFcfa(d.amount),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.brown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              DataCell(Text(d.method.label)),
              DataCell(StatusChip(d.status)),
              DataCell(Text(d.phone ?? '—')),
            ],
          ),
      ],
    );
  }
}

// ---- Details -----------------------------------------------------------------

/// All fields of a donation, plus "Masquer / Afficher le nom" for admins.
/// Reads the row from the list, so it updates in place after a change.
class DonationDetailsDialog extends ConsumerStatefulWidget {
  const DonationDetailsDialog({
    super.key,
    required this.donationId,
    required this.filters,
  });

  final int donationId;
  final DonationFilters filters;

  @override
  ConsumerState<DonationDetailsDialog> createState() =>
      _DonationDetailsDialogState();
}

class _DonationDetailsDialogState extends ConsumerState<DonationDetailsDialog> {
  bool _busy = false;

  Future<void> _toggleName(AdminDonation d) async {
    final hide = !d.nameHidden;
    final ok = await confirmAction(
      context,
      title: hide ? AppStrings.hideName : AppStrings.showName,
      message: hide ? AppStrings.hideNameConfirm : AppStrings.showNameConfirm,
      destructive: hide,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(donationsListProvider(widget.filters).notifier)
          .setNameHidden(d.id, hidden: hide);
      if (mounted) {
        showSuccess(
          context,
          hide ? AppStrings.nameHiddenDone : AppStrings.nameShownDone,
        );
      }
    } on ApiException catch (e) {
      if (mounted) showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items =
        ref.watch(donationsListProvider(widget.filters)).valueOrNull?.items ??
        const <AdminDonation>[];
    final d = items.where((e) => e.id == widget.donationId).firstOrNull;
    final writer = canWrite(ref);

    return AlertDialog(
      title: const Text(AppStrings.donationDetails),
      content: SizedBox(
        width: 480,
        child: d == null
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Field(AppStrings.colReference, SelectableText(d.reference)),
                    _Field(AppStrings.colAmount, Text(formatFcfa(d.amount))),
                    _Field(AppStrings.colMethod, Text(d.method.label)),
                    _Field(AppStrings.colStatus, StatusChip(d.status)),
                    _Field(AppStrings.colName, NameWithBadges(d)),
                    _Field(AppStrings.fieldPublicName, Text(d.publicName)),
                    _Field(AppStrings.colPhone, Text(d.phone ?? '—')),
                    _Field(
                      AppStrings.fieldCreatedAt,
                      Text(Formatters.formatDateTime(d.createdAt)),
                    ),
                    _Field(
                      AppStrings.fieldConfirmedAt,
                      Text(
                        d.confirmedAt == null
                            ? '—'
                            : Formatters.formatDateTime(d.confirmedAt!),
                      ),
                    ),
                    if (d.hiddenByAdminId != null)
                      _Field(
                        AppStrings.fieldHiddenBy,
                        Text('${d.hiddenByAdminId}'),
                      ),
                  ],
                ),
              ),
      ),
      actions: [
        if (writer && d != null && d.donorName != null)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _toggleName(d),
            icon: Icon(
              d.nameHidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            label: Text(d.nameHidden ? AppStrings.showName : AppStrings.hideName),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.adminClose),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(label, style: AppTextStyles.bodySmall),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }
}
