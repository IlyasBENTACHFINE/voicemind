import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/failures.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/export_service.dart';
import '../../../core/services/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../../authentication/data/auth_repository.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../subscriptions/data/billing_service.dart';
import '../../subscriptions/data/entitlement_repository.dart';
import '../../synchronization/data/sync_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final config = ref.watch(appConfigProvider);
    final user = ref.watch(currentUserProvider);
    final ent = ref.watch(entitlementsProvider).value;
    final sync = ref.watch(syncControllerProvider);

    Widget group(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(child: Column(children: children)),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ConstrainedContent(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            group(l.profile, [
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: Text(l.displayName),
                subtitle: Text(s.displayName.isEmpty ? '—' : s.displayName),
                onTap: () async {
                  final c = TextEditingController(text: s.displayName);
                  final v = await showDialog<String>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(l.displayName),
                      content: TextField(
                        controller: c,
                        autofocus: true,
                        maxLength: 40,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(l.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, c.text),
                          child: Text(l.save),
                        ),
                      ],
                    ),
                  );
                  if (v != null) await ctrl.setDisplayName(v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(
                  user?.email != null
                      ? l.signedInAs(user!.email!)
                      : l.guestAccount,
                ),
                trailing: user == null && config.hasBackend
                    ? TextButton(
                        onPressed: () => context.push(Routes.auth),
                        child: Text(l.createAccount),
                      )
                    : null,
              ),
            ]),
            group(l.subscription, [
              ListTile(
                leading: Icon(
                  Icons.workspace_premium_outlined,
                  color: ent?.isPro ?? false ? AppColors.accent : null,
                ),
                title: Text(ent?.isPro ?? false ? l.planPro : l.planFree),
                subtitle: ent == null
                    ? null
                    : Text(
                        l.usageOf(
                          ent.recordingsUsed,
                          ent.limits.monthlyRecordings,
                        ),
                      ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.paywall),
              ),
              if (ref.read(billingServiceProvider).isAvailable)
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined),
                  title: Text(l.manageSubscription),
                  onTap: () async {
                    final url = await ref
                        .read(billingServiceProvider)
                        .managementUrl();
                    if (url != null) {
                      await launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              if (config.hasBackend && user != null)
                ListTile(
                  leading: sync == SyncStatus.running
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded),
                  title: Text(l.syncNow),
                  subtitle: Text(
                    !(ent?.limits.cloudSync ?? false)
                        ? l.syncProOnly
                        : s.lastSyncAt == null
                        ? '—'
                        : l.lastSynced(
                            DateFormat.yMMMd(context.localeName)
                                .add_Hm()
                                .format(s.lastSyncAt!),
                          ),
                  ),
                  enabled: ent?.limits.cloudSync ?? false,
                  onTap: () async {
                    final r = await ref
                        .read(syncControllerProvider.notifier)
                        .sync();
                    if (context.mounted) {
                      showSnack(context, r == null ? l.syncFailed : l.syncDone);
                    }
                  },
                ),
              if (config.isDemo && kDebugMode)
                SwitchListTile(
                  secondary: const Icon(Icons.science_outlined),
                  title: const Text('Preview Pro UI (demo only)'),
                  subtitle: const Text(
                    'Debug builds without a backend. Grants nothing on a real server.',
                  ),
                  value: s.demoProOverride,
                  onChanged: ctrl.setDemoProOverride,
                ),
            ]),
            group(l.transcriptionSettings, [
              ListTile(
                leading: const Icon(Icons.graphic_eq_rounded),
                title: Text(l.transcriptionSettings),
                subtitle: Text(l.transcriptionSettingsSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.transcriptionSettings),
              ),
            ]),
            group(l.language, [
              RadioGroup<String?>(
                groupValue: s.localeCode,
                onChanged: ctrl.setLocale,
                child: Column(
                  children: [
                    for (final (code, label) in [
                      (null, l.systemDefault),
                      ('en', 'English'),
                      ('fr', 'Français'),
                      ('ar', 'العربية'),
                    ])
                      RadioListTile<String?>(value: code, title: Text(label)),
                  ],
                ),
              ),
            ]),
            group(l.theme, [
              Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l.themeSystem),
                      icon: const Icon(Icons.brightness_auto_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l.themeLight),
                      icon: const Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l.themeDark),
                      icon: const Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) => ctrl.setThemeMode(v.first),
                ),
              ),
            ]),
            group(l.privacyPrefs, [
              ListTile(
                leading: const Icon(Icons.notifications_none_rounded),
                title: Text(l.notifications),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await ref
                      .read(notificationServiceProvider)
                      .requestPermission();
                  await ref.read(reminderRepositoryProvider).rescheduleAll();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.mic_none_rounded),
                title: Text(l.audioRetention),
                subtitle: Text(l.audioRetentionBody),
                value: s.audioRetention,
                onChanged: ctrl.setAudioRetention,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.insights_outlined),
                title: Text(l.analyticsOptIn),
                subtitle: Text(l.analyticsOptInBody),
                value: s.analyticsEnabled,
                onChanged: (v) async {
                  await ctrl.setAnalytics(v);
                  await ref.read(analyticsProvider).setEnabled(v);
                },
              ),
            ]),
            group(l.exportData, [
              ListTile(
                leading: const Icon(Icons.data_object_rounded),
                title: Text(l.exportJson),
                onTap: () => _export(context, ref, 'json'),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(l.exportPdf),
                trailing: ent?.limits.pdfExport ?? false
                    ? null
                    : const Icon(Icons.lock_outline_rounded, size: 18),
                onTap: () => (ent?.limits.pdfExport ?? false)
                    ? _export(context, ref, 'pdf')
                    : context.push(Routes.paywall),
              ),
            ]),
            group(l.about, [
              ListTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: Text(l.help),
                onTap: () => launchUrl(
                  Uri(
                    scheme: 'mailto',
                    path: config.supportEmail,
                    query: 'subject=VoiceMind support',
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(l.privacyPolicy),
                onTap: () => launchUrl(Uri.parse(config.privacyPolicyUrl)),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l.termsOfService),
                onTap: () => launchUrl(Uri.parse(config.termsUrl)),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: Text(l.version('1.0.0')),
              ),
              ListTile(
                leading: const Icon(Icons.gavel_outlined),
                title: Text(l.openSourceLicenses),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: l.appName,
                  applicationVersion: '1.0.0',
                ),
              ),
            ]),
            group(l.deleteAccount, [
              if (user != null)
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: Text(l.signOut),
                  onTap: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    await ref.read(syncServiceProvider)?.resetCursors();
                    await ref.read(billingServiceProvider).identify(null);
                  },
                ),
              if (user != null)
                ListTile(
                  leading: const Icon(
                    Icons.person_remove_outlined,
                    color: AppColors.danger,
                  ),
                  title: Text(
                    l.deleteAccount,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                  onTap: () => _deleteAccount(context, ref),
                ),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppColors.danger,
                ),
                title: Text(
                  l.deleteLocalData,
                  style: const TextStyle(color: AppColors.danger),
                ),
                onTap: () async {
                  final ok = await confirmDialog(
                    context,
                    title: l.deleteLocalData,
                    body: l.deleteLocalConfirm,
                    destructive: true,
                    confirmLabel: l.delete,
                  );
                  if (!ok) return;
                  await _wipeLocal(ref);
                  if (context.mounted) context.go(Routes.splash);
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  static Future<void> _wipeLocal(WidgetRef ref) async {
    await ref.read(notificationServiceProvider).cancelAll();
    await ref.read(databaseProvider).wipe();
    await ref.read(settingsProvider.notifier).resetAll();
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String format,
  ) async {
    final svc = ref.read(exportServiceProvider);
    unawaited(
      ref.read(analyticsProvider).log(AnalyticsEvent.exportRequested, {
        'format': format,
      }),
    );
    try {
      final f = format == 'pdf'
          ? await svc.exportPdf()
          : await svc.exportJson();
      await svc.share(f);
    } catch (_) {
      if (context.mounted) showSnack(context, context.l10n.errorGeneric);
    }
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l.deleteAccount,
      body: l.deleteAccountConfirm,
      destructive: true,
      confirmLabel: l.delete,
    );
    if (!ok) return;
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      await _wipeLocal(ref);
      if (context.mounted) context.go(Routes.splash);
    } on AppFailure catch (f) {
      if (context.mounted) {
        showSnack(
          context,
          f.kind == FailureKind.offline ? l.requiresConnection : l.errorGeneric,
        );
      }
    } catch (_) {
      if (context.mounted) showSnack(context, l.errorGeneric);
    }
  }
}
