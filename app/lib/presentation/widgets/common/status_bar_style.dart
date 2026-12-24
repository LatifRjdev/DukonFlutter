import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

/// Status bar icons that can be read on a page of the current theme. App bars
/// and pages with a purple top sit above this and say what they need themselves.
class StatusBarStyle extends StatelessWidget {
  final Widget child;

  const StatusBarStyle({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.light
          ? AppTheme.darkStatusIcons
          : AppTheme.lightStatusIcons,
      child: child,
    );
  }
}
