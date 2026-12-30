import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../widgets/common/app_snackbar.dart';

Future<void> launchCall(BuildContext context, String phone) =>
    _launch(context, 'tel', phone, launchUrl);

Future<void> launchSms(
  BuildContext context,
  String phone, {
  Future<bool> Function(Uri uri) launch = launchUrl,
}) =>
    _launch(context, 'sms', phone, launch);

/// Tries without asking `canLaunchUrl` first: Android answers no to it for
/// every app the manifest does not list, installed or not.
Future<void> _launch(
  BuildContext context,
  String scheme,
  String phone,
  Future<bool> Function(Uri uri) launch,
) async {
  var opened = false;
  try {
    opened = await launch(
        Uri(scheme: scheme, path: phone.replaceAll(RegExp(r'[\s()\-]'), '')));
  } catch (_) {
    // Nothing on this phone handles it, as on a tablet without a SIM card.
  }
  if (!opened && context.mounted) {
    AppSnackbar.info(
        context, AppLocalizations.of(context)!.snackContactAppMissing(phone));
  }
}
