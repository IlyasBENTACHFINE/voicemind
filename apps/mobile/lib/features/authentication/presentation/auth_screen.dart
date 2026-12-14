import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/failures.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/voice_widgets.dart';
import '../data/auth_repository.dart';

/// Email sign in / sign up / reset, Google & Apple OAuth, guest mode.
/// Guest data stays local and is uploaded on first sync after sign-up.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
    } on AppFailure catch (f) {
      setState(
        () =>
            _error = f.message.isEmpty ? context.l10n.errorGeneric : f.message,
      );
    } catch (_) {
      setState(() => _error = context.l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continue() async {
    await ref.read(settingsProvider.notifier).setAuthChoiceMade(true);
    if (mounted) context.go(Routes.home);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    await _run(() async {
      if (_signUp) {
        final r = await repo.signUpWithEmail(_email.text, _password.text);
        if (!mounted) return;
        if (r == SignUpOutcome.confirmationRequired) {
          showSnack(context, context.l10n.checkEmailConfirm);
          setState(() => _signUp = false);
          return;
        }
        showSnack(context, context.l10n.guestMigrated);
      } else {
        await repo.signInWithEmail(_email.text, _password.text);
      }
      await _continue();
    });
  }

  Future<void> _reset() async {
    final l = context.l10n;
    if (!_isEmail(_email.text)) {
      setState(() => _error = l.invalidEmail);
      return;
    }
    await _run(() async {
      await ref.read(authRepositoryProvider).resetPassword(_email.text);
      if (mounted) showSnack(context, l.resetSent);
    });
  }

  static bool _isEmail(String s) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s.trim());

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final repo = ref.watch(authRepositoryProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ConstrainedContent(
          maxWidth: 460,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: Space.xl),
              const Center(child: VoiceMindLogo(size: 64)),
              const SizedBox(height: Space.lg),
              Text(
                l.authTitle,
                textAlign: TextAlign.center,
                style: t.headlineSmall,
              ),
              const SizedBox(height: Space.sm),
              Text(
                repo.isAvailable ? l.authSubtitle : l.authUnavailableDemo,
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Space.xl),
              if (repo.isAvailable) ...[
                Form(
                  key: _form,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(labelText: l.email),
                        validator: (v) =>
                            _isEmail(v ?? '') ? null : l.invalidEmail,
                      ),
                      const SizedBox(height: Space.md),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        autofillHints: [
                          _signUp
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: InputDecoration(labelText: l.password),
                        validator: (v) =>
                            (v ?? '').length >= 8 ? null : l.passwordTooShort,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: Space.md),
                  Text(
                    _error!,
                    style: t.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: Space.lg),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_signUp ? l.signUp : l.signIn),
                ),
                if (!_signUp)
                  TextButton(
                    onPressed: _busy ? null : _reset,
                    child: Text(l.forgotPassword),
                  ),
                TextButton(
                  onPressed: () => setState(() => _signUp = !_signUp),
                  child: Text(_signUp ? l.alreadyHaveAccount : l.noAccount),
                ),
                const SizedBox(height: Space.md),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _run(repo.signInWithGoogle),
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: Text(l.continueWithGoogle),
                ),
                if (Platform.isIOS) ...[
                  const SizedBox(height: Space.sm),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _run(repo.signInWithApple),
                    icon: const Icon(Icons.apple_rounded),
                    label: Text(l.continueWithApple),
                  ),
                ],
                const SizedBox(height: Space.lg),
                const Divider(),
                const SizedBox(height: Space.lg),
              ],
              OutlinedButton(
                onPressed: _busy ? null : _continue,
                child: Text(l.continueAsGuest),
              ),
              const SizedBox(height: Space.sm),
              Text(
                l.guestNotice,
                textAlign: TextAlign.center,
                style: t.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
