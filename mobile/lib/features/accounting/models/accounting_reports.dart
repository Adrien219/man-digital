import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String _amount(Object? raw) =>
    parseMoney(raw).toStringAsFixed(2).replaceAll('.', ',');

/// Rapport mensuel pour le conseil, prêt pour le PDF, l'impression et le CSV.
Report buildMonthlyReport(
  AppLocalizations l10n,
  Map<String, dynamic> data, {
  required String monthText,
}) {
  final Map<String, dynamic> currencies =
      data['currencies'] as Map<String, dynamic>;
  final Map<String, dynamic>? consolidated =
      data['consolidated_usd'] as Map<String, dynamic>?;
  final Map<String, dynamic>? rate =
      data['exchange_rate'] as Map<String, dynamic>?;
  final Map<String, dynamic> sheets =
      data['count_sheets'] as Map<String, dynamic>;
  final List<Object?> gaps = sheets['discrepancies'] as List<Object?>;
  final Map<String, dynamic> pending =
      data['pending_expenses'] as Map<String, dynamic>;

  ReportSection lines(String title, List<Object?> rows) => ReportSection(
    title: title,
    columns: <String>[
      l10n.accCategoryLabel,
      l10n.accThisMonth,
      l10n.accPreviousMonth,
      l10n.accVariation,
    ],
    rows: <List<String>>[
      for (final Object? row in rows)
        if (row is Map<String, dynamic>)
          <String>[
            row['label'] as String,
            _amount(row['amount']),
            _amount(row['previous']),
            _amount(row['variation']),
          ],
    ],
  );

  return Report(
    title: l10n.accReportDocumentTitle(monthText),
    fileName:
        'rapport_${data['year']}_${(data['month'] as int).toString().padLeft(2, '0')}',
    subtitle: data['is_closed'] == true
        ? l10n.accMonthClosed
        : l10n.accMonthOpen,
    sections: <ReportSection>[
      for (final String code in <String>['USD', 'CDF'])
        if (currencies[code]
            case final Map<String, dynamic> part) ...<ReportSection>[
          ReportSection(
            title: code,
            fields: <(String, String)>[
              (
                l10n.accTotalIncome,
                formatMoney(
                  parseMoney(part['total_income']),
                  CurrencyCode.fromCode(code),
                ),
              ),
              (
                l10n.accTotalExpenses,
                formatMoney(
                  parseMoney(part['total_expenses']),
                  CurrencyCode.fromCode(code),
                ),
              ),
              (
                l10n.accResult,
                formatMoney(
                  parseMoney(part['result']),
                  CurrencyCode.fromCode(code),
                ),
              ),
              (
                l10n.accPreviousResult,
                formatMoney(
                  parseMoney(part['previous_result']),
                  CurrencyCode.fromCode(code),
                ),
              ),
            ],
          ),
          if ((part['income'] as List<Object?>).isNotEmpty)
            lines(l10n.accIncomeOf(code), part['income'] as List<Object?>),
          if ((part['expenses'] as List<Object?>).isNotEmpty)
            lines(l10n.accExpensesOf(code), part['expenses'] as List<Object?>),
        ],
      ReportSection(
        title: l10n.accAccountsTitle,
        columns: <String>[
          l10n.accAccountLabel,
          l10n.accOpening,
          l10n.treasuryEntries,
          l10n.treasuryExits,
          l10n.accClosing,
          l10n.donationCurrencyLabel,
        ],
        rows: <List<String>>[
          for (final Object? a in data['accounts'] as List<Object?>)
            if (a is Map<String, dynamic>)
              <String>[
                a['name'] as String,
                _amount(a['opening']),
                _amount(a['entries']),
                _amount(a['exits']),
                _amount(a['closing']),
                a['currency'] as String,
              ],
        ],
      ),
      ReportSection(
        title: l10n.accConsolidatedTitle,
        fields: <(String, String)>[
          if (consolidated == null)
            (l10n.accRateLabel, l10n.accNoRate)
          else ...<(String, String)>[
            (
              l10n.accRateLabel,
              l10n.accRateValue(
                parseMoney(rate?['cdf_per_usd']).toStringAsFixed(2),
              ),
            ),
            (
              l10n.accTotalIncome,
              formatMoney(
                parseMoney(consolidated['total_income']),
                CurrencyCode.usd,
              ),
            ),
            (
              l10n.accTotalExpenses,
              formatMoney(
                parseMoney(consolidated['total_expenses']),
                CurrencyCode.usd,
              ),
            ),
            (
              l10n.accCashTotal,
              formatMoney(parseMoney(consolidated['cash']), CurrencyCode.usd),
            ),
          ],
          (l10n.accSheetsCount, '${sheets['count']}'),
          (l10n.accPendingExpenses, '${pending['count']}'),
          if ((data['unassigned_operations'] as int? ?? 0) > 0)
            (l10n.accUnassignedOperations, '${data['unassigned_operations']}'),
        ],
      ),
      if (gaps.isNotEmpty)
        ReportSection(
          title: l10n.accGapsTitle,
          columns: <String>[
            l10n.accServiceLabel,
            l10n.accFirstCount,
            l10n.accSecondCount,
            l10n.accGapLabel,
            l10n.accGapComment,
          ],
          rows: <List<String>>[
            for (final Object? g in gaps)
              if (g is Map<String, dynamic>)
                <String>[
                  '${g['service_label']} (${g['currency']})',
                  _amount(g['first_count']),
                  _amount(g['second_count']),
                  _amount(g['difference']),
                  (g['comment'] as String?) ?? '',
                ],
          ],
        ),
    ],
  );
}

/// Attestation annuelle des dons d'un membre.
Report buildAnnualStatement(AppLocalizations l10n, Map<String, dynamic> data) {
  final Map<String, dynamic> member = data['member'] as Map<String, dynamic>;
  final String name = '${member['first_name']} ${member['last_name']}';
  final Map<String, dynamic> totals = data['totals'] as Map<String, dynamic>;
  return Report(
    title: l10n.accAttestationDocumentTitle(data['year'] as int),
    fileName:
        'attestation_${data['year']}_${(member['last_name'] as String).toLowerCase()}',
    subtitle: l10n.accAttestationIntro(name, data['year'] as int),
    sections: <ReportSection>[
      ReportSection(
        fields: <(String, String)>[
          (l10n.accAttestationNumber, data['number'] as String),
          for (final MapEntry<String, dynamic> entry in totals.entries)
            (
              l10n.accAttestationTotal(entry.key),
              formatMoney(
                parseMoney((entry.value as Map<String, dynamic>)['total']),
                CurrencyCode.fromCode(entry.key),
              ),
            ),
          for (final MapEntry<String, dynamic> entry in totals.entries)
            if ((entry.value as Map<String, dynamic>)['dime'] != null)
              (
                l10n.accAttestationTithes(entry.key),
                formatMoney(
                  parseMoney((entry.value as Map<String, dynamic>)['dime']),
                  CurrencyCode.fromCode(entry.key),
                ),
              ),
        ],
      ),
      ReportSection(
        columns: <String>[
          l10n.donationReceiptDateLabel,
          l10n.accDonationType,
          l10n.accReceiptNumber,
          l10n.donationAmountLabel,
          l10n.donationCurrencyLabel,
        ],
        rows: <List<String>>[
          for (final Object? d in data['donations'] as List<Object?>)
            if (d is Map<String, dynamic>)
              <String>[
                formatDate(parseDate(d['date']) ?? DateTime.now()),
                donationTypeText(l10n, d['type'] as String?),
                (d['receipt_number'] as String?) ?? '',
                _amount(d['amount']),
                d['currency'] as String,
              ],
        ],
      ),
    ],
  );
}

String donationTypeText(AppLocalizations l10n, String? code) => switch (code) {
  'dime' => l10n.donationTypeDime,
  'offrande' => l10n.donationTypeOffrande,
  'projet' => l10n.donationTypeProjet,
  'don_special' => l10n.accDonationTypeSpecial,
  _ => code ?? '',
};
