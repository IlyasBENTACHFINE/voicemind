import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/plan_limits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/voice_widgets.dart';
import '../data/billing_service.dart';
import '../data/entitlement_repository.dart';

final _packagesProvider = FutureProvider.autoDispose<List<StorePackage>>(
  (ref) => ref.watch(billingServiceProvider).packages(),
);

/// Shows ONLY store-provided prices. If billing isn't configured or the
/// store returns no products, the screen says so — nothing is faked.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  String? _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(analyticsProvider).log(AnalyticsEvent.paywallViewed));
  }

  Future<void> _buy(StorePackage p) async {
    final l = context.l10n;
    setState(() => _busy = true);
    unawaited(
      ref.read(analyticsProvider).log(AnalyticsEvent.purchaseStarted, {
        'plan': p.period,
      }),
    );
    final r = await ref.read(billingServiceProvider).purchase(p);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case PurchaseOutcome.success:
        unawaited(
          ref.read(analyticsProvider).log(AnalyticsEvent.purchaseCompleted, {
            'plan': p.period,
          }),
        );
        await ref.read(entitlementsProvider.notifier).refresh();
        if (!mounted) return;
        showSnack(context, l.purchaseSuccess);
        context.pop();
      case PurchaseOutcome.cancelled:
        showSnack(context, l.purchaseCancelled);
      case PurchaseOutcome.pending:
        showSnack(context, l.purchasePending);
      case PurchaseOutcome.failed:
        showSnack(context, l.purchaseFailed);
      case PurchaseOutcome.notConfigured:
        showSnack(context, l.paywallStoreUnavailable);
    }
  }

  Future<void> _restore() async {
    final l = context.l10n;
    unawaited(ref.read(analyticsProvider).log(AnalyticsEvent.restoreTapped));
    setState(() => _busy = true);
    final ok = await ref.read(billingServiceProvider).restore();
    await ref.read(entitlementsProvider.notifier).refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, ok ? l.purchaseSuccess : l.nothingRestored);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final config = ref.watch(appConfigProvider);
    final billing = ref.watch(billingServiceProvider);
    final packages = ref.watch(_packagesProvider);
    final ent = ref.watch(entitlementsProvider).value;
    String mins(int s) => s >= 60 ? '${s ~/ 60} min' : '$s s';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: ConstrainedContent(
          maxWidth: 520,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              const Center(child: VoiceMindLogo(size: 64)),
              const SizedBox(height: Space.lg),
              Text(
                l.paywallTitle,
                textAlign: TextAlign.center,
                style: t.headlineMedium,
              ),
              const SizedBox(height: Space.sm),
              Text(
                l.paywallSubtitle,
                textAlign: TextAlign.center,
                style: t.bodyMedium,
              ),
              const SizedBox(height: Space.xl),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(2.2),
                      1: FlexColumnWidth(),
                      2: FlexColumnWidth(),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      _row(
                        context,
                        '',
                        l.compareFree,
                        l.comparePro,
                        header: true,
                      ),
                      _row(
                        context,
                        l.featRecordings,
                        '${PlanLimits.free.monthlyRecordings}',
                        '${PlanLimits.pro.monthlyRecordings}',
                      ),
                      _row(
                        context,
                        l.featLength,
                        mins(PlanLimits.free.maxRecordingSeconds),
                        mins(PlanLimits.pro.maxRecordingSeconds),
                      ),
                      _row(context, l.featSync, '—', '✓'),
                      _row(context, l.featExport, '—', '✓'),
                      _row(context, l.featStats, '—', '✓'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.xl),
              if (ent?.isPro ?? false)
                Pill(
                  label: l.alreadyPro,
                  icon: Icons.verified_rounded,
                  color: AppColors.accent,
                )
              else if (!billing.isAvailable)
                _Unavailable(message: l.paywallStoreUnavailable)
              else
                packages.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) =>
                      _Unavailable(message: l.paywallStoreUnavailable),
                  data: (pkgs) {
                    if (pkgs.isEmpty) {
                      return _Unavailable(message: l.paywallStoreUnavailable);
                    }
                    _selected ??= pkgs
                        .firstWhere(
                          (p) => p.period == 'annual',
                          orElse: () => pkgs.first,
                        )
                        .id;
                    final sel = pkgs.firstWhere(
                      (p) => p.id == _selected,
                      orElse: () => pkgs.first,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final p in pkgs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PackageOption(
                              package: p,
                              selected: p.id == _selected,
                              title: p.period == 'annual'
                                  ? l.paywallAnnual
                                  : l.paywallMonthly,
                              onTap: () => setState(() => _selected = p.id),
                            ),
                          ),
                        const SizedBox(height: Space.sm),
                        FilledButton(
                          onPressed: _busy ? null : () => _buy(sel),
                          child: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l.subscribe),
                        ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: Space.sm),
              if (billing.isAvailable)
                TextButton(
                  onPressed: _busy ? null : _restore,
                  child: Text(l.restorePurchases),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(config.termsUrl)),
                    child: Text(l.terms),
                  ),
                  const Text('·'),
                  TextButton(
                    onPressed: () =>
                        launchUrl(Uri.parse(config.privacyPolicyUrl)),
                    child: Text(l.privacy),
                  ),
                ],
              ),
              const SizedBox(height: Space.xl),
            ],
          ),
        ),
      ),
    );
  }

  TableRow _row(
    BuildContext context,
    String a,
    String b,
    String c, {
    bool header = false,
  }) {
    final style = header
        ? Theme.of(context).textTheme.labelLarge
        : Theme.of(context).textTheme.bodyMedium;
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(a, style: style),
        ),
        Center(child: Text(b, style: style)),
        Center(
          child: Text(
            c,
            style: style?.copyWith(
              color: header ? AppColors.primary : null,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PackageOption extends StatelessWidget {
  const _PackageOption({
    required this.package,
    required this.selected,
    required this.title,
    required this.onTap,
  });
  final StorePackage package;
  final bool selected;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      shape: RoundedRectangleBorder(
        borderRadius: Radii.card,
        side: BorderSide(
          color: selected
              ? AppColors.primary
              : Theme.of(context).colorScheme.outline,
          width: selected ? 2 : 1,
        ),
      ),
      color: Theme.of(context).colorScheme.surface,
      child: InkWell(
        borderRadius: Radii.card,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (package.introOffer != null)
                      Text(
                        context.l10n.paywallTrial,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.accent),
                      ),
                  ],
                ),
              ),
              // Exactly the store-localized price string.
              Text(
                package.priceString,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: Radii.card,
    ),
    child: Row(
      children: [
        const Icon(Icons.storefront_outlined),
        const SizedBox(width: 12),
        Expanded(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}
