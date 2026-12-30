import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../domain/entities/staff_invite.dart';
import '../common/app_button.dart';

/// Shows the owner a new invite code, to be read out or sent on.
class StaffInviteSheet extends StatelessWidget {
  final StaffInvite invite;
  final String phone;

  const StaffInviteSheet({super.key, required this.invite, required this.phone});

  static Future<void> show(
    BuildContext context, {
    required StaffInvite invite,
    required String phone,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        // The code cannot be seen again, so a stray touch must not close it.
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => StaffInviteSheet(invite: invite, phone: phone),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final button = l10n.acceptInviteTitle;
    final date = DateFormat('dd.MM.yyyy').format(invite.expiresAt);
    final secondary = TextStyle(color: context.textSecondary, fontSize: 14);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.inviteCode,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            SelectableText(
              invite.code,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                letterSpacing: 8,
              ),
            ),
            Text(
              l10n.staffInviteExpiry(date),
              textAlign: TextAlign.center,
              style: secondary,
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              l10n.staffInviteInstructions(button, phone),
              textAlign: TextAlign.center,
              style: secondary,
            ),
            const SizedBox(height: AppConstants.spacingLg),
            AppButton(
              text: l10n.share,
              icon: Icons.share,
              onPressed: () => Share.share(
                l10n.staffInviteShareText(button, phone, invite.code, date),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            AppButton(
              text: l10n.done,
              type: AppButtonType.text,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
