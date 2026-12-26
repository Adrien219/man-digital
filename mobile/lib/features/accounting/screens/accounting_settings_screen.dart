import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Toutes les rubriques, actives ou non, pour l'écran de paramètres.
final FutureProvider<List<Map<String, dynamic>>> allCategoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((Ref ref) async {
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList(
            '/rubriques',
            query: <String, dynamic>{'inclure_inactives': true},
          );
      return rows
          .where((Map<String, dynamic> r) => r['is_system'] != true)
          .toList(growable: false);
    });

String accountKindLabel(AppLocalizations l10n, CashAccountKind kind) =>
    switch (kind) {
      CashAccountKind.especes => l10n.accKindCash,
      CashAccountKind.mpesa => 'M-Pesa',
      CashAccountKind.orangeMoney => 'Orange Money',
      CashAccountKind.airtelMoney => 'Airtel Money',
      CashAccountKind.banque => l10n.accKindBank,
    };

/// Code technique tiré du libellé : « Fête de Noël » → « fete_de_noel_4821 ».
String categoryCodeFromLabel(String label, {int? seed}) {
  const Map<String, String> accents = <String, String>{
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'œ': 'oe',
  }; // fmt: skip
  final String plain = label
      .toLowerCase()
      .split('')
      .map((String ch) => accents[ch] ?? ch)
      .join()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final String base = plain.isEmpty ? 'rubrique' : plain;
  final String suffix =
      ((seed ?? DateTime.now().millisecondsSinceEpoch) % 10000).toString();
  final String cut = base.length > 40 ? base.substring(0, 40) : base;
  return '${cut}_$suffix';
}

/// Paramètres de la comptabilité : caisses et rubriques (trésorier, super admin).
class AccountingSettingsScreen extends ConsumerWidget {
  const AccountingSettingsScreen({super.key});

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    try {
      await action();
      refreshAccounting(ref);
      ref.invalidate(categoriesProvider);
      ref.invalidate(allCategoriesProvider);
      if (context.mounted) showMessage(context, l10n.accSettingsSaved);
    } catch (error) {
      if (context.mounted) showAccountingError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canWriteAccounting(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accSettingsTitle)),
        body: const AccessDeniedView(),
      );
    }
    final repo = ref.read(accountingRepositoryProvider);
    final List<CashAccount> accounts =
        ref.watch(cashAccountsProvider).value ?? const <CashAccount>[];
    final List<Map<String, dynamic>> categories =
        ref.watch(allCategoriesProvider).value ??
        const <Map<String, dynamic>>[];
    final TextTheme text = Theme.of(context).textTheme;

    Widget categorySection(bool income) => Card(
      child: Column(
        children: <Widget>[
          for (final Map<String, dynamic> c in categories.where(
            (Map<String, dynamic> c) => (c['direction'] == 'entree') == income,
          ))
            SwitchListTile(
              dense: true,
              title: Text('${c['label']}'),
              value: c['is_active'] == true,
              onChanged: (bool on) => _run(
                context,
                ref,
                () => repo.patch('/rubriques/${c['id']}', <String, dynamic>{
                  'is_active': on,
                }),
              ),
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          Text(l10n.accSettingsHint, style: text.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(child: SectionTitle(l10n.accAccountsTitle)),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final Map<String, dynamic>? body = await showDialog(
                    context: context,
                    builder: (_) => const _AccountDialog(),
                  );
                  if (body != null && context.mounted) {
                    await _run(context, ref, () => repo.post('/caisses', body));
                  }
                },
                icon: const Icon(Icons.add),
                label: Text(l10n.accSettingsNewAccount),
              ),
            ],
          ),
          Card(
            child: Column(
              children: <Widget>[
                for (final CashAccount a in accounts)
                  SwitchListTile(
                    dense: true,
                    secondary: Icon(accountKindIcon(a.kind)),
                    title: Text(a.name),
                    subtitle: Text(formatMoney(a.balance, a.currency)),
                    value: a.isActive,
                    onChanged: (bool on) => _run(
                      context,
                      ref,
                      () => repo.patch('/caisses/${a.id}', <String, dynamic>{
                        'is_active': on,
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(child: SectionTitle(l10n.accSettingsCategories)),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final Map<String, dynamic>? body = await showDialog(
                    context: context,
                    builder: (_) => const _CategoryDialog(),
                  );
                  if (body != null && context.mounted) {
                    await _run(
                      context,
                      ref,
                      () => repo.post('/rubriques', body),
                    );
                  }
                },
                icon: const Icon(Icons.add),
                label: Text(l10n.accSettingsNewCategory),
              ),
            ],
          ),
          Text(l10n.accSettingsIncome, style: text.titleSmall),
          categorySection(true),
          const SizedBox(height: 8),
          Text(l10n.accSettingsExpense, style: text.titleSmall),
          categorySection(false),
        ],
      ),
    );
  }
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog();

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _opening = TextEditingController(text: '0');
  CashAccountKind _kind = CashAccountKind.especes;
  CurrencyCode _currency = CurrencyCode.usd;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double? opening = _opening.text.trim() == '0'
        ? 0
        : parseAmount(_opening.text);
    final bool valid = _name.text.trim().isNotEmpty && opening != null;
    return AlertDialog(
      title: Text(l10n.accSettingsNewAccount),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.accSettingsName),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CashAccountKind>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: l10n.accSettingsKind),
              items: <DropdownMenuItem<CashAccountKind>>[
                for (final CashAccountKind k in CashAccountKind.values)
                  DropdownMenuItem<CashAccountKind>(
                    value: k,
                    child: Text(accountKindLabel(l10n, k)),
                  ),
              ],
              onChanged: (CashAccountKind? k) =>
                  setState(() => _kind = k ?? _kind),
            ),
            const SizedBox(height: 12),
            SegmentedButton<CurrencyCode>(
              segments: <ButtonSegment<CurrencyCode>>[
                for (final CurrencyCode c in CurrencyCode.values)
                  ButtonSegment<CurrencyCode>(value: c, label: Text(c.code)),
              ],
              selected: <CurrencyCode>{_currency},
              onSelectionChanged: (Set<CurrencyCode> s) =>
                  setState(() => _currency = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _opening,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.accSettingsOpening),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(<String, dynamic>{
                  'name': _name.text.trim(),
                  'kind': _kind.code,
                  'currency': _currency.code,
                  'opening_balance': opening.toStringAsFixed(2),
                })
              : null,
          child: Text(l10n.actionCreate),
        ),
      ],
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog();

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final TextEditingController _label = TextEditingController();
  bool _income = true;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String label = _label.text.trim();
    return AlertDialog(
      title: Text(l10n.accSettingsNewCategory),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _label,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.accSettingsName),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                value: true,
                label: Text(l10n.accSettingsIncome),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text(l10n.accSettingsExpense),
              ),
            ],
            selected: <bool>{_income},
            onSelectionChanged: (Set<bool> s) =>
                setState(() => _income = s.first),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: label.isEmpty
              ? null
              : () => Navigator.of(context).pop(<String, dynamic>{
                  'code': categoryCodeFromLabel(label),
                  'label': label,
                  'direction': _income ? 'entree' : 'sortie',
                }),
          child: Text(l10n.actionCreate),
        ),
      ],
    );
  }
}
