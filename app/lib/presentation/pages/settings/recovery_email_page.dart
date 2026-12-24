import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/email.dart';
import '../../blocs/recovery_email/recovery_email_bloc.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/code_field.dart';

/// Attaches the address password codes go to: address and current password
/// first, then the code from the letter.
///
/// Right after registration both are already known, so the code is requested at
/// once, and the step can be skipped.
class RecoveryEmailPage extends StatefulWidget {
  final String? registeredEmail;
  final String? registeredPassword;

  const RecoveryEmailPage({
    super.key,
    this.registeredEmail,
    this.registeredPassword,
  });

  @override
  State<RecoveryEmailPage> createState() => _RecoveryEmailPageState();
}

class _RecoveryEmailPageState extends State<RecoveryEmailPage> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController =
      TextEditingController(text: widget.registeredEmail);
  late final _passwordController =
      TextEditingController(text: widget.registeredPassword);
  final _codeController = TextEditingController();

  bool get _afterRegistration => widget.registeredEmail != null;

  @override
  void initState() {
    super.initState();
    if (_afterRegistration) _requestCode();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _requestCode() {
    _codeController.clear();
    context.read<RecoveryEmailBloc>().add(RecoveryEmailCodeRequested(
          _emailController.text.trim(),
          _passwordController.text,
        ));
  }

  void _submitAddress() {
    if (_formKey.currentState!.validate()) _requestCode();
  }

  void _submitCode() => context
      .read<RecoveryEmailBloc>()
      .add(RecoveryEmailCodeSubmitted(_codeController.text));

  void _leave({required bool confirmed}) => _afterRegistration
      ? context.go(RouteNames.createStore)
      : context.pop(confirmed);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recoveryEmailTitle),
        actions: [
          if (_afterRegistration)
            TextButton(
              onPressed: () => _leave(confirmed: false),
              child: Text(l10n.skip),
            ),
        ],
      ),
      body: BlocConsumer<RecoveryEmailBloc, RecoveryEmailState>(
        listener: (context, state) {
          if (state.error case final error?) {
            AppSnackbar.error(context, error.resolve(l10n));
          }
          if (state.confirmed) {
            AppSnackbar.success(
              context,
              AppMessage.recoveryEmailConfirmed.resolve(l10n),
            );
            _leave(confirmed: true);
          }
        },
        builder: (context, state) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: state.sentTo == null
                  ? _addressStep(l10n, state)
                  : _codeStep(l10n, state, state.sentTo!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _explanation(String text) => Text(
        text,
        style: TextStyle(color: context.textSecondary, fontSize: 16),
      );

  List<Widget> _addressStep(AppLocalizations l10n, RecoveryEmailState state) =>
      [
        _explanation(l10n.recoveryEmailSubtitle),
        const SizedBox(height: AppConstants.spacingLg),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                key: const ValueKey('email'),
                controller: _emailController,
                label: l10n.email,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline,
                validator: (v) =>
                    looksLikeEmail(v?.trim() ?? '') ? null : l10n.emailInvalid,
              ),
              const SizedBox(height: AppConstants.spacingMd),
              AppTextField(
                key: const ValueKey('password'),
                controller: _passwordController,
                label: l10n.currentPassword,
                obscureText: true,
                prefixIcon: Icons.lock_outline,
                validator: (v) =>
                    v == null || v.isEmpty ? l10n.currentPasswordRequired : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spacingXl),
        AppButton(
          text: l10n.forgotPasswordSendCodeButton,
          isLoading: state.loading,
          onPressed: _submitAddress,
        ),
      ];

  List<Widget> _codeStep(
    AppLocalizations l10n,
    RecoveryEmailState state,
    String sentTo,
  ) =>
      [
        _explanation(l10n.otpInstructions(sentTo)),
        const SizedBox(height: AppConstants.spacingLg),
        CodeField(controller: _codeController),
        const SizedBox(height: AppConstants.spacingXl),
        ListenableBuilder(
          listenable: _codeController,
          builder: (context, _) => AppButton(
            text: l10n.confirm,
            isLoading: state.loading,
            onPressed: _codeController.text.length == CodeField.length ? _submitCode : null,
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),
        TextButton(
          onPressed: state.loading ? null : _requestCode,
          child: Text(l10n.otpResendButton),
        ),
        TextButton(
          onPressed: state.loading
              ? null
              : () => context
                  .read<RecoveryEmailBloc>()
                  .add(const RecoveryEmailAddressReopened()),
          child: Text(l10n.recoveryEmailChangeAddress),
        ),
      ];
}
