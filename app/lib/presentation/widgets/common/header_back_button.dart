import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// The way back for a screen that is a tab in one place and is opened on top
/// of another screen in a second one. As a tab it has nowhere to go back to,
/// and this takes no room.
class HeaderBackButton extends StatelessWidget {
  const HeaderBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (!(ModalRoute.of(context)?.canPop ?? false)) {
      return const SizedBox.shrink();
    }
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: AppLocalizations.of(context)!.back,
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}
