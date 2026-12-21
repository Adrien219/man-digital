import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/accounting/models/accounting_reports.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/accounting/screens/ledger_screens.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Affiche un rapport (titres, champs, tableaux) tel qu'il sera exporté.
class ReportView extends StatelessWidget {
  const ReportView({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(report.title, style: text.titleLarge),
        if (report.subtitle != null)
          Text(report.subtitle!, style: text.bodySmall),
        for (final ReportSection section in report.sections) ...<Widget>[
          const SizedBox(height: 16),
          if (section.title != null)
            Text(section.title!, style: text.titleMedium),
          for (final (String label, String value) in section.fields)
            Row(
              children: <Widget>[
                Expanded(child: Text(label)),
                Text(value, style: text.titleSmall),
              ],
            ),
          if (section.columns.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 16,
                columns: <DataColumn>[
                  for (final String column in section.columns)
                    DataColumn(label: Text(column)),
                ],
                rows: <DataRow>[
                  for (final List<String> row in section.rows)
                    DataRow(
                      cells: <DataCell>[
                        for (final String cell in row) DataCell(Text(cell)),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// Rapport mensuel pour le conseil, avec comparaison au mois précédent.
class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  ConsumerState<MonthlyReportScreen> createState() =>
      _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accReportTitle)),
        body: const AccessDeniedView(),
      );
    }
    final AsyncValue<Cached<Object?>> async = ref.watch(
      monthlyReportProvider((_month.year, _month.month)),
    );
    final Cached<Object?>? cached = async.value;
    final Report? report = cached == null
        ? null
        : buildMonthlyReport(
            l10n,
            cached.data as Map<String, dynamic>,
            monthText: monthLabel(context, _month),
          );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.accReportTitle),
        actions: <Widget>[if (report != null) ReportMenu(report: () => report)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          MonthPicker(
            value: _month,
            onChanged: (DateTime m) => setState(() => _month = m),
          ),
          if (cached?.fromCache ?? false)
            CachedNotice(fetchedAt: cached!.fetchedAt),
          if (async.hasError && report == null)
            Text(accountingErrorText(l10n, async.error!))
          else if (report == null)
            const LinearProgressIndicator()
          else
            ReportView(report: report),
        ],
      ),
    );
  }
}

/// Attestation annuelle des dons : le membre pour lui-même, la trésorerie pour tous.
class AnnualStatementScreen extends ConsumerStatefulWidget {
  const AnnualStatementScreen({super.key});

  @override
  ConsumerState<AnnualStatementScreen> createState() =>
      _AnnualStatementScreenState();
}

class _AnnualStatementScreenState extends ConsumerState<AnnualStatementScreen> {
  int _year = DateTime.now().year;
  String? _memberId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserModel? user = ref.watch(authProvider).user;
    final bool staff = canViewAccounting(user?.role);
    final String? memberId = staff ? _memberId : user?.memberId;
    if (user == null || (!staff && memberId == null)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accAttestationTitle)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.accAttestationNoMember),
        ),
      );
    }
    final AsyncValue<Cached<Object?>>? async = memberId == null
        ? null
        : ref.watch(annualStatementProvider((memberId, _year)));
    final Cached<Object?>? cached = async?.value;
    final Report? report = cached == null
        ? null
        : buildAnnualStatement(l10n, cached.data as Map<String, dynamic>);
    final List<MemberModel> members = staff
        ? (ref.watch(allMembersProvider).value ?? const <MemberModel>[])
        : const <MemberModel>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.accAttestationTitle),
        actions: <Widget>[if (report != null) ReportMenu(report: () => report)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (staff)
            DropdownButtonFormField<String>(
              initialValue: _memberId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.accAttestationMember),
              items: <DropdownMenuItem<String>>[
                for (final MemberModel m in members)
                  DropdownMenuItem<String>(
                    value: m.id,
                    child: Text(m.fullName),
                  ),
              ],
              onChanged: (String? id) => setState(() => _memberId = id),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: l10n.accPreviousYear,
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => _year--),
              ),
              Text('$_year', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                tooltip: l10n.accNextYear,
                icon: const Icon(Icons.chevron_right),
                onPressed: _year >= DateTime.now().year
                    ? null
                    : () => setState(() => _year++),
              ),
            ],
          ),
          if (cached?.fromCache ?? false)
            CachedNotice(fetchedAt: cached!.fetchedAt),
          if (async == null)
            const SizedBox.shrink()
          else if (async.hasError && report == null)
            Text(accountingErrorText(l10n, async.error!))
          else if (report == null)
            const LinearProgressIndicator()
          else
            ReportView(report: report),
        ],
      ),
    );
  }
}
