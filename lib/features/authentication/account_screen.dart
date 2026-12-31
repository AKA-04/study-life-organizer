import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/env.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import 'cloud.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _isNew = false, _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function(AppLocalizations l) job) async {
    final l = context.l;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      message = await job(l);
    } on AuthException catch (e) {
      message = switch (e.code) {
        'invalid_credentials' => l.badLogin,
        'email_not_confirmed' => l.confirmEmail,
        'user_already_exists' || 'email_exists' => l.emailTaken,
        'weak_password' => l.passwordShort,
        _ => l.cloudFailed,
      };
    } on Object {
      message = l.cloudFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final cloud = ref.read(cloudProvider.notifier);
    final email = _email.text.trim();
    _run((l) async {
      if (_isNew) return await cloud.signUp(email, _password.text) ? l.confirmEmail : null;
      await cloud.signIn(email, _password.text);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final state = ref.watch(cloudProvider);
    final cloud = ref.read(cloudProvider.notifier);
    final fmt = ref.watch(fmtProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.account)),
      body: !Env.hasCloud
          ? EmptyState(icon: Icons.cloud_off_rounded, title: l.cloudOffTitle, body: l.cloudOffBody)
          : ListView(padding: context.page(16, 16), children: [
              if (state.signedIn)
                SoftCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(state.email!, textDirection: TextDirection.ltr, style: context.text.titleMedium),
                    const SizedBox(height: 6),
                    Text(switch (state.phase) {
                      SyncPhase.syncing => l.syncing,
                      SyncPhase.offline => l.syncOffline,
                      SyncPhase.failed => l.syncFailed,
                      SyncPhase.otherAccount => l.syncOtherAccount,
                      SyncPhase.idle => state.lastSync == null ? l.syncReady : l.syncedAt(fmt.time(state.lastSync!)),
                    }),
                    const SizedBox(height: 14),
                    FilledButton(
                        onPressed: state.phase == SyncPhase.syncing ? null : cloud.sync, child: Text(l.syncNow)),
                    const SizedBox(height: 8),
                    OutlinedButton(
                        onPressed: _busy ? null : () => _run((_) async {
                              await cloud.signOut();
                              return null;
                            }),
                        child: Text(l.signOut)),
                    TextButton(
                        style: TextButton.styleFrom(foregroundColor: context.colors.error),
                        onPressed: _busy
                            ? null
                            : () async {
                                if (!await confirm(context, l.deleteAccount, l.deleteAccountBody, l.delete)) return;
                                await _run((_) async {
                                  await cloud.deleteAccount();
                                  return null;
                                });
                              },
                        child: Text(l.deleteAccount)),
                  ]),
                )
              else
                Form(
                  key: _form,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(l.accountWhy),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(labelText: l.email),
                        validator: (v) =>
                            RegExp(r'^\S+@\S+\.\S+$').hasMatch(v!.trim()) ? null : l.badEmail),
                    const SizedBox(height: 12),
                    TextFormField(
                        controller: _password,
                        obscureText: true,
                        textDirection: TextDirection.ltr,
                        autofillHints: [_isNew ? AutofillHints.newPassword : AutofillHints.password],
                        decoration: InputDecoration(labelText: l.password),
                        validator: (v) => v!.length < 8 ? l.passwordShort : null),
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: _busy ? null : _submit, child: Text(_isNew ? l.createAccount : l.signIn)),
                    TextButton(
                        onPressed: () => setState(() => _isNew = !_isNew),
                        child: Text(_isNew ? l.haveAccount : l.noAccount)),
                  ]),
                ),
              if (_message != null)
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_message!, textAlign: TextAlign.center)),
            ]),
    );
  }
}
