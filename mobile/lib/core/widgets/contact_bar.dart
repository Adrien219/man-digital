import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/actions/device_actions.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Boutons d'appel, SMS, WhatsApp et e-mail, selon les coordonnées connues.
class ContactBar extends ConsumerWidget {
  const ContactBar({super.key, this.phone, this.email});

  final String? phone;
  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DeviceActions device = ref.read(deviceActionsProvider);
    final String? number = phone;
    final String? address = email;

    Widget button(IconData icon, String label, Future<bool> Function() action) {
      return OutlinedButton.icon(
        icon: Icon(icon, size: 18),
        label: Text(label),
        onPressed: () async {
          final bool opened = await action();
          if (!opened && context.mounted) {
            showMessage(context, l10n.actionUnavailable);
          }
        },
      );
    }

    // Un navigateur d'ordinateur ne sait ni appeler ni envoyer de SMS :
    // le numéro est copié et l'utilisateur le compose sur son téléphone.
    Future<bool> copyNumber(String phone) async {
      await device.copy(phone);
      if (context.mounted) showMessage(context, l10n.phoneCopiedNotice(phone));
      return true;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        if (number != null) ...<Widget>[
          button(
            Icons.call_outlined,
            l10n.actionCall,
            () => kIsWeb ? copyNumber(number) : device.call(number),
          ),
          button(
            Icons.sms_outlined,
            l10n.actionSms,
            () => kIsWeb ? copyNumber(number) : device.sms(number),
          ),
          button(
            Icons.chat_outlined,
            l10n.actionWhatsapp,
            () => device.whatsapp(number),
          ),
        ],
        if (address != null)
          button(
            Icons.mail_outline,
            l10n.actionEmail,
            () => device.email(address),
          ),
      ],
    );
  }
}
