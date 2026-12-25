import 'package:flutter/material.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Largeur du panneau des réglages de la page (colonne de droite).
const double kPagePanelWidth = 340;

/// Page avec un panneau de réglages : à droite sur grand écran, dans une
/// feuille ouverte par [PagePanelButton] sur téléphone.
class PageWithPanel extends StatelessWidget {
  const PageWithPanel({
    super.key,
    required this.title,
    required this.panel,
    required this.child,
  });

  /// Titre du panneau, par exemple « Réglages de la comptabilité ».
  final String title;

  /// Contenu du panneau : filtres, actions et réglages de la page.
  final List<Widget> panel;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isDesktop(context)) return child;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: child),
        Container(
          width: kPagePanelWidth,
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border(left: BorderSide(color: AppColors.outlineSoft)),
          ),
          child: _PanelBody(title: title, panel: panel),
        ),
      ],
    );
  }
}

/// Bouton « Réglages » de la barre du haut, visible seulement sur téléphone.
class PagePanelButton extends StatelessWidget {
  const PagePanelButton({super.key, required this.title, required this.panel});

  final String title;
  final List<Widget> panel;

  @override
  Widget build(BuildContext context) {
    if (isDesktop(context)) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return IconButton(
      tooltip: l10n.panelOpen,
      icon: const Icon(Icons.tune),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (BuildContext sheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
            ),
            child: _PanelBody(title: title, panel: panel),
          ),
        ),
      ),
    );
  }
}

class _PanelBody extends StatelessWidget {
  const _PanelBody({required this.title, required this.panel});

  final String title;
  final List<Widget> panel;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(Icons.tune, color: AppColors.gold),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: 16),
        ...panel,
      ],
    );
  }
}

/// Ligne d'action du panneau : grande icône, verbe clair, explication courte.
class PanelAction extends StatelessWidget {
  const PanelAction({
    super.key,
    required this.icon,
    required this.label,
    this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceMid,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: CircleAvatar(
            backgroundColor: AppColors.goldContainer,
            child: Icon(icon, color: AppColors.gold),
          ),
          title: Text(label),
          subtitle: hint == null ? null : Text(hint!),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            // Sur téléphone, le panneau est une feuille : on la referme.
            if (!isDesktop(context)) Navigator.of(context).maybePop();
            onTap();
          },
        ),
      ),
    );
  }
}
