import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/email.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../l10n/new_password_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/phone_input_field.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String get _email => _emailController.text.trim();

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(AuthRegisterRequested(
        phone: '+992${_phoneController.text}',
        password: _passwordController.text,
        name: _nameController.text,
        email: _email.isEmpty ? null : _email,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            if (_email.isEmpty) {
              context.go(RouteNames.createStore);
            } else {
              context.go(RouteNames.recoveryEmail, extra: {
                'email': _email,
                'password': _passwordController.text,
              });
            }
          } else if (state is AuthFailure) {
            AppSnackbar.error(context, state.message.resolve(l10n));
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.registerTitle,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(l10n.registerSubtitle,
                  style: TextStyle(color: context.textSecondary, fontSize: 16)),
                const SizedBox(height: 32),
                AppTextField(
                  controller: _nameController,
                  label: l10n.name,
                  prefixIcon: Icons.person_outline,
                  validator: (v) => v == null || v.isEmpty ? l10n.enterName : null,
                ),
                const SizedBox(height: 16),
                PhoneInputField(
                  controller: _phoneController,
                  validator: (v) {
                    if (v == null || v.length < 9) return l10n.phoneRequired;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _emailController,
                  label: l10n.registerEmailLabel,
                  helper: l10n.registerEmailHelper,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.mail_outline,
                  validator: (v) {
                    final email = v?.trim() ?? '';
                    return email.isEmpty || looksLikeEmail(email)
                        ? null
                        : l10n.emailInvalid;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _passwordController,
                  label: l10n.password,
                  obscureText: true,
                  prefixIcon: Icons.lock_outline,
                  validator: (v) {
                    final error = newPasswordError(v, l10n);
                    if (error != null) return error;
                    final contacts = [
                      '+992${_phoneController.text}',
                      _email.toLowerCase(),
                    ];
                    return contacts.contains(v!.trim())
                        ? l10n.registerPasswordSameAsContact
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _confirmController,
                  label: l10n.confirmPassword,
                  obscureText: true,
                  prefixIcon: Icons.lock_outline,
                  validator: (v) {
                    if (v != _passwordController.text) return l10n.passwordsDoNotMatch;
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    return AppButton(
                      text: l10n.register,
                      onPressed: _submit,
                      isLoading: state is AuthLoading,
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.hasAccount),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: Text(l10n.login),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
