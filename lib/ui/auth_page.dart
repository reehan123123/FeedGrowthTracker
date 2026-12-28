import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

String _authMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-login-credentials':
      return 'That email or password is not correct.';
    case 'email-already-in-use':
      return 'An account with this email already exists. Try signing in.';
    case 'weak-password':
      return 'Choose a stronger password (at least 8 characters).';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a moment and try again.';
    case 'network-request-failed':
      return 'Network problem. Check your connection and try again.';
    default:
      return 'Sign-in failed. Please try again.';
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppBackdrop(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              BrandMark(),
              SizedBox(height: 24),
              SkeletonBox(height: 120, radius: 24),
              SizedBox(height: 16),
              SkeletonBox(height: 84, radius: 24),
              SizedBox(height: 12),
              SkeletonBox(height: 84, radius: 24),
              SizedBox(height: 12),
              SkeletonBox(height: 84, radius: 24),
            ],
          ),
        ),
      ),
    ),
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({required this.controller, super.key});
  final AppController controller;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool busy = false;
  bool obscure = true;
  String? error;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    error = c.authNotice;
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  String? validateEmail(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? validatePassword(String? v) {
    final t = v ?? '';
    if (t.isEmpty) return 'Enter your password.';
    if (register && t.length < 8) return 'Use at least 8 characters.';
    return null;
  }

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        await c.signUp(email.text.trim(), password.text);
        if (mounted && c.auth?.currentUser == null) {
          showNotice(
            context,
            'Account created. Check your email to confirm it, then sign in.',
          );
          setState(() => register = false);
        }
      } else {
        await c.signIn(email.text.trim(), password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authMessage(e));
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Something went wrong. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> forgotPassword() async {
    final problem = validateEmail(email.text);
    if (problem != null) {
      setState(
        () =>
            error = 'Enter your email above first, then tap “Forgot password”.',
      );
      return;
    }
    try {
      await c.sendPasswordReset(email.text.trim());
      if (mounted) {
        showNotice(
          context,
          'If that account exists, a reset link is on its way.',
        );
      }
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'We could not send the reset email right now.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final form = _buildForm(context);
              if (wide) {
                return Row(
                  children: [
                    Expanded(child: _HeroPanel(palette: p)),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: form,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        const BrandMark(),
                        const SizedBox(height: 8),
                        Text(
                          'A calmer way to remember the little moments.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.muted),
                        ),
                        const SizedBox(height: 22),
                        form,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final configured = c.auth != null;
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.all(26),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('FeedGrowthTracker', style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              configured
                  ? (register ? 'Create your account' : 'Welcome back')
                  : 'Try it out on this device',
              style: textTheme.bodyLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            if (!configured) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.amber.shade800,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Firebase is not available. This is local demo mode; '
                        'no data leaves this browser.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GradientButton(
                icon: Icons.play_circle_outline_rounded,
                label: 'Try the local demo',
                onPressed: c.enterDemo,
              ),
            ] else ...[
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                validator: validateEmail,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: password,
                obscureText: obscure,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  register ? AutofillHints.newPassword : AutofillHints.password,
                ],
                validator: validatePassword,
                onFieldSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: obscure ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => obscure = !obscure),
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (!register)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : forgotPassword,
                    child: const Text('Forgot password?'),
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          error!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              GradientButton(
                icon: register
                    ? Icons.person_add_alt_1_rounded
                    : Icons.login_rounded,
                label: busy
                    ? 'Please wait…'
                    : (register ? 'Create account' : 'Sign in'),
                onPressed: busy ? null : submit,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        register = !register;
                        error = null;
                      }),
                child: Text(
                  register
                      ? 'Already have an account? Sign in'
                      : 'New here? Create an account',
                ),
              ),
            ],
            const DisclaimerNote(),
          ],
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.palette});
  final BabyPalette palette;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget feature(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: palette.deep),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                Text(
                  text,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.soft, palette.accentSoft],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(size: 48),
          const SizedBox(height: 28),
          Text(
            'A calmer way to remember the little moments.',
            style: textTheme.headlineLarge,
          ),
          const SizedBox(height: 28),
          feature(
            Icons.timer_rounded,
            'One-handed feed timer',
            'Start, extend and stop — it keeps counting even if you close the tab.',
          ),
          feature(
            Icons.straighten_rounded,
            'Gentle growth records',
            'Log weight and length whenever you measure.',
          ),
          feature(
            Icons.lock_rounded,
            'Private by design',
            'Only you can see your baby’s records.',
          ),
        ],
      ),
    );
  }
}
