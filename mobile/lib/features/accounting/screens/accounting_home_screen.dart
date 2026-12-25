import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/layout/page_panel.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/accounting/widgets/operation_sheets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/refresh_action.dart';

/// Espace Comptabilité : soldes des caisses et accès aux fonctions selon le rôle.
class AccountingHomeScreen extends ConsumerWidget {
  const AccountingHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    await ref.read(accountingRepositoryProvider).flushOutbox();
    refreshAccounting(ref);
    ref.invalidate(categoriesProvider);
    await ref.read(cashAccountsProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserModel? user = ref.watch(authProvider).user;
    final UserRole? role = user?.role;
    if (!canOpenAccounting(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accTitle)),
        body: const AccessDeniedView(),
      );
    }
    final List<Widget> actions = <Widget>[
      if (canCountOfferings(role))
        ActionTile(
          icon: Icons.calculate_outlined,
          label: l10n.accSheetsTitle,
          onTap: () => context.push('/comptabilite/bordereaux'),
        ),
      ActionTile(
        icon: Icons.request_quote_outlined,
        label: l10n.accExpensesTitle,
        onTap: () => context.push('/comptabilite/depenses'),
      ),
      if (canWriteAccounting(role)) ...<Widget>[
        ActionTile(
          icon: Icons.add_card_outlined,
          label: l10n.accNewOperation,
          onTap: () => showOperationSheet(context),
        ),
        ActionTile(
          icon: Icons.swap_horiz,
          label: l10n.accTransferTitle,
          onTap: () => showTransferSheet(context),
        ),
      ],
      if (canViewAccounting(role)) ...<Widget>[
        ActionTile(
          icon: Icons.volunteer_activism_outlined,
          label: l10n.accPendingTitle,
          onTap: () => context.push('/comptabilite/dons-a-encaisser'),
        ),
        ActionTile(
          icon: Icons.receipt_long_outlined,
          label: l10n.accJournalTitle,
          onTap: () => context.push('/comptabilite/operations'),
        ),
        ActionTile(
          icon: Icons.summarize_outlined,
          label: l10n.accReportTitle,
          onTap: () => context.push('/comptabilite/rapport'),
        ),
      ],
    ];

    // Réglages de la page : à droite sur grand écran, bouton « Réglages »
    // en haut sur téléphone.
    final List<Widget> settings = <Widget>[
      if (canWriteAccounting(role))
        PanelAction(
          icon: Icons.tune,
          label: l10n.accSettingsTitle,
          hint: l10n.accPanelSettingsHint,
          onTap: () => context.push('/comptabilite/parametres'),
        ),
      if (canViewAccounting(role)) ...<Widget>[
        PanelAction(
          icon: Icons.currency_exchange,
          label: l10n.accRatesTitle,
          hint: l10n.accPanelRatesHint,
          onTap: () => context.push('/comptabilite/taux'),
        ),
        PanelAction(
          icon: Icons.lock_clock_outlined,
          label: l10n.accClosingTitle,
          hint: l10n.accPanelClosingHint,
          onTap: () => context.push('/comptabilite/clotures'),
        ),
        PanelAction(
          icon: Icons.fact_check_outlined,
          label: l10n.accStatementsTitle,
          hint: l10n.accPanelStatementsHint,
          onTap: () => context.push('/comptabilite/releves'),
        ),
        PanelAction(
          icon: Icons.workspace_premium_outlined,
          label: l10n.accAttestationTitle,
          hint: l10n.accPanelAttestationHint,
          onTap: () => context.push('/comptabilite/attestation'),
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.accTitle),
        actions: <Widget>[
          RefreshAction(onRefresh: () => _refresh(ref)),
          if (settings.isNotEmpty)
            PagePanelButton(title: l10n.accPanelTitle, panel: settings),
        ],
      ),
      body: PageWithPanel(
        title: l10n.accPanelTitle,
        panel: settings,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              const _OutboxCard(),
              if (canViewAccounting(role)) ...<Widget>[
                const _PendingDonationsCard(),
                SectionTitle(l10n.accAccountsTitle),
                const _AccountsList(),
                const SizedBox(height: 16),
              ],
              // Même grille que les espaces de gestion de l'accueil.
              GridView.extent(
                maxCrossAxisExtent: 240,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountsList extends ConsumerWidget {
  const _AccountsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ref
        .watch(cashAccountsProvider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (Object error, _) => Text(accountingErrorText(l10n, error)),
          data: (List<CashAccount> accounts) {
            final List<CashAccount> shown = accounts
                .where((CashAccount a) => a.isActive || a.balance != 0)
                .toList(growable: false);
            return Card(
              child: Column(
                children: <Widget>[
                  for (final CashAccount account in shown)
                    ListTile(
                      dense: true,
                      leading: Icon(accountKindIcon(account.kind)),
                      title: Text(account.name),
                      trailing: Text(
                        formatMoney(account.balance, account.currency),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      onTap: () => context.push(
                        '/comptabilite/operations?caisse=${account.id}',
                      ),
                    ),
                ],
              ),
            );
          },
        );
  }
}

/// Rappel des dons confirmés qui attendent d'entrer dans une caisse.
class _PendingDonationsCard extends ConsumerWidget {
  const _PendingDonationsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int count = ref.watch(pendingDonationsProvider).value?.length ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.volunteer_activism_outlined),
        title: Text(l10n.accPendingBanner(count)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/comptabilite/dons-a-encaisser'),
      ),
    );
  }
}

/// Créations faites hors ligne : en attente d'envoi ou refusées par le serveur.
class _OutboxCard extends ConsumerWidget {
  const _OutboxCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<AccountingOutboxTableData> items =
        ref.watch(accountingOutboxProvider).value ??
        const <AccountingOutboxTableData>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.accOutboxTitle(items.length),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final AccountingOutboxTableData item in items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  item.lastError == null
                      ? Icons.schedule_send_outlined
                      : Icons.error_outline,
                ),
                title: Text(item.label),
                subtitle: Text(
                  item.lastError ?? formatDateTime(item.createdAt),
                ),
                trailing: item.lastError == null
                    ? null
                    : IconButton(
                        tooltip: l10n.accOutboxDiscard,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref
                            .read(accountingRepositoryProvider)
                            .discard(item.id),
                      ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  final int sent = await ref
                      .read(accountingRepositoryProvider)
                      .flushOutbox();
                  refreshAccounting(ref);
                  if (context.mounted) {
                    showMessage(context, l10n.accOutboxSent(sent));
                  }
                },
                icon: const Icon(Icons.send_outlined),
                label: Text(l10n.accOutboxSend),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
