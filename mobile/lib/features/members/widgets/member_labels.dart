import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String memberStatusLabel(AppLocalizations l10n, MemberStatus status) =>
    switch (status) {
      MemberStatus.membreBaptise => l10n.memberStatusBaptise,
      MemberStatus.converti => l10n.memberStatusConverti,
      MemberStatus.visiteur => l10n.memberStatusVisiteur,
    };
