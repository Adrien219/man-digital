import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

const String hiddenAmount = '••••';

class AmountsHiddenButton extends ConsumerWidget {
  const AmountsHiddenButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool hidden = ref.watch(amountsHiddenProvider);
    return IconButton(
      tooltip: hidden ? l10n.showAmounts : l10n.hideAmounts,
      icon: Icon(
        hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: ref.read(amountsHiddenProvider.notifier).toggle,
    );
  }
}
