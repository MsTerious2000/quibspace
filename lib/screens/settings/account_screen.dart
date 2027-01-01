import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/theme_mode_provider.dart';
import 'package:quibspace/core/utils/app_error_logger.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:quibspace/core/widgets/user_avatar_circle.dart';
import 'package:quibspace/data/providers/auth_providers.dart';
import 'package:quibspace/data/remote/cloud_sync_service.dart';
import 'package:quibspace/data/remote/laravel_auth_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _busy = false;
  bool _isSyncing = false;

  Future<int?> _lastSyncAt() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(CloudSyncService.lastSuccessfulSyncKey);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final sessionAsync = ref.watch(accountSessionProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatUserError(
                      'Unable to load your profile. Please try again.',
                      error,
                      context: 'AccountScreen.profile',
                      stackTrace: stackTrace,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => ref.invalidate(profileProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ],
              ),
              data: (user) {
                final session = sessionAsync.asData?.value;
                final isSignedIn = session != null;
                final avatarUrl = isSignedIn
                    ? (session.avatarUrl ?? user.avatarUrl)
                    : null;
                return Column(
                  children: [
                    UserAvatarCircle(imageUrl: avatarUrl, size: 200),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        isSignedIn ? session.name : user.name,
                        style: textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Center(
                      child: Text(
                        isSignedIn
                            ? session.email ?? 'Google account'
                            : 'Not signed in',
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (isSignedIn) ...[
                      ListTile(
                        leading: Icon(
                          session.isPro
                              ? Icons.workspace_premium_rounded
                              : Icons.cloud_off_rounded,
                        ),
                        title: Text(
                          session.isPro ? 'QuibSpace Pro' : 'Free account',
                        ),
                        subtitle: Text(
                          session.isPro
                              ? 'Your data can sync to your account'
                              : 'Cloud sync is available to Pro members',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy || _isSyncing
                            ? null
                            : () => _confirmSignOut(session, user.id),
                        icon: _busy
                            ? const _ButtonSpinner()
                            : const Icon(Icons.logout_rounded),
                        label: const Text('Sign out'),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: (_busy || sessionAsync.isLoading)
                            ? null
                            : () => _signIn(user.id),
                        icon: _busy
                            ? const _ButtonSpinner()
                            : const Icon(Icons.login_rounded),
                        label: const Text('Sign in with Google'),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 20),
            const Icon(Icons.cloud_sync_rounded, size: 48),
            const SizedBox(height: 10),
            Text(
              'Cloud Sync & Storage',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your data is saved on this device first. When signed in as a Pro '
              'member and online, QuibSpace syncs it to your account while the '
              'app is open. Sync also runs automatically about once a minute.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            sessionAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Text(
                formatUserError(
                  'Unable to read account details. Please try again.',
                  error,
                  context: 'AccountScreen.session',
                  stackTrace: stackTrace,
                ),
              ),
              data: (account) {
                if (account == null) {
                  return const ListTile(
                    leading: Icon(Icons.cloud_off_rounded),
                    title: Text('Sign in to connect cloud sync'),
                    subtitle: Text('Your local data remains available offline.'),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: Icon(
                        account.isPro
                            ? Icons.workspace_premium_rounded
                            : Icons.cloud_off_rounded,
                      ),
                      title: Text(
                        account.isPro ? 'Pro sync enabled' : 'Pro required',
                      ),
                      subtitle: Text(
                        account.isPro
                            ? 'Signed in as ${account.email ?? account.name}'
                            : 'Sync is disabled until Pro is enabled for your account.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _isSyncing || !account.isPro
                          ? null
                          : () => _sync(account),
                      icon: _isSyncing
                          ? const _ButtonSpinner()
                          : const Icon(Icons.sync_rounded),
                      label: Text(_isSyncing ? 'Syncing…' : 'Sync now'),
                    ),
                    TextButton(
                      onPressed: _isSyncing ? null : () => _refresh(),
                      child: const Text('Refresh account / Pro status'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            FutureBuilder<int?>(
              future: _lastSyncAt(),
              builder: (context, snapshot) {
                final value = snapshot.data;
                final label = value == null
                    ? 'Not synced yet'
                    : 'Last successful sync: ${DateTime.fromMillisecondsSinceEpoch(value).toLocal()}';
                return ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: Text(label),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- actions

  Future<void> _sync(AccountSession session) async {
    setState(() => _isSyncing = true);
    try {
      await ref.read(cloudSyncServiceProvider).syncNow(session);
      // Sync may have written a new theme into preferences; reload it.
      ref.invalidate(themeModeProvider);
      if (!mounted) return;
      setState(() {});
      _showMessage('Your data is synced.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Unable to sync data: ${_errorText(error)}');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _signIn(String localUserId) async {
    setState(() => _busy = true);
    final AccountSession session;
    try {
      session = await ref.read(laravelAuthApiProvider).signInWithGoogle();
      await ref
          .read(usersRepositoryProvider)
          .attachGoogleAccount(
            localUserId,
            name: session.name,
            email: session.email ?? '',
            avatarUrl: session.avatarUrl,
            googleSubjectId: session.googleSubjectId,
          );
      ref.invalidate(accountSessionProvider);
      ref.invalidate(profileProvider);
    } catch (error) {
      if (mounted) setState(() => _busy = false);
      if (error is GoogleSignInException &&
          error.code == GoogleSignInExceptionCode.canceled) {
        _showMessage('Sign-in was cancelled.');
      } else {
        _showMessage('Unable to connect Google account: ${_errorText(error)}');
      }
      return;
    }

    if (mounted) setState(() => _busy = false);
    _showMessage(
      session.isPro
          ? 'Google account connected.'
          : 'Google account connected. Your data stays local until Pro is enabled.',
    );
    if (!session.isPro) return;

    // A failed first sync must not look like a failed sign-in.
    try {
      await ref.read(cloudSyncServiceProvider).syncNow(session);
      // Sync may have written a new theme into preferences; reload it.
      ref.invalidate(themeModeProvider);
      if (mounted) setState(() {});
    } catch (error) {
      _showMessage(
        'Connected, but the first sync failed: ${_errorText(error)}. '
        'You can retry below.',
      );
    }
  }

  Future<void> _confirmSignOut(
    AccountSession session,
    String localUserId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your data stays on this device. You can sign in again at any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _signOut(session, localUserId);
  }

  Future<void> _signOut(AccountSession session, String localUserId) async {
    setState(() => _busy = true);
    try {
      // The API class clears the stored session even if the server call fails.
      await ref.read(laravelAuthApiProvider).signOut(session);
    } catch (_) {
      // Ignore: the local session is already cleared.
    }
    try {
      await ref.read(usersRepositoryProvider).detachGoogleAccount(localUserId);
    } catch (_) {}
    ref.invalidate(accountSessionProvider);
    ref.invalidate(profileProvider);
    if (mounted) setState(() => _busy = false);
    _showMessage('Signed out.');
  }

  // Pull down to re-check the account (e.g. after Pro was enabled).
  Future<void> _refresh() async {
    final session = ref.read(accountSessionProvider).asData?.value;
    if (session == null) return;
    try {
      await ref.read(laravelAuthApiProvider).refreshAccount(session);
      ref.invalidate(accountSessionProvider);
    } catch (error) {
      _showMessage('Could not refresh your account: ${_errorText(error)}');
    }
  }

  // ---------------------------------------------------------------- helpers

  void _showMessage(String text) => context.showAppSnackBar(text);

  String _errorText(Object error) {
    if (error is ApiException) {
      return error.message;
    }
    if (error is GoogleSignInException) {
      return formatUserError(
        'Google Sign-In could not be completed. Please try again.',
        'code=${error.code.name}, description=${error.description}',
        context: 'GoogleSignIn',
      );
    }
    return formatUserError(
      'Something went wrong. Please try again.',
      error,
      context: 'AccountScreen',
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
