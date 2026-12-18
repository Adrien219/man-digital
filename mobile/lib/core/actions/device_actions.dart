import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Actions confiées à l'appareil : contacter, copier, partager, imprimer.
///
/// Les écrans passent par cette classe plutôt que par les plugins, ce qui
/// permet de la remplacer dans les tests.
class DeviceActions {
  const DeviceActions();

  /// Renvoient `false` si l'appareil n'a pas d'application adaptée.
  Future<bool> call(String phone) => _open(Uri(scheme: 'tel', path: phone));

  Future<bool> sms(String phone) => _open(Uri(scheme: 'sms', path: phone));

  Future<bool> whatsapp(String phone) =>
      _open(Uri.https('wa.me', '/${phone.replaceAll(RegExp(r'\D'), '')}'));

  Future<bool> email(String address) =>
      _open(Uri(scheme: 'mailto', path: address));

  Future<void> copy(String text) => Clipboard.setData(ClipboardData(text: text));

  Future<void> shareText(String text, {String? subject}) =>
      SharePlus.instance.share(ShareParams(text: text, subject: subject));

  /// Ouvre le partage de l'appareil, ou télécharge le fichier à défaut.
  Future<void> shareFile(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
  }) {
    return SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        fileNameOverrides: <String>[fileName],
      ),
    );
  }

  Future<void> printPdf(Uint8List bytes, {required String name}) =>
      Printing.layoutPdf(name: name, onLayout: (_) => bytes);

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }
}

final Provider<DeviceActions> deviceActionsProvider =
    Provider<DeviceActions>((ref) => const DeviceActions());
