import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_processing/data/capture_processor.dart';
import '../../features/subscriptions/data/entitlement_repository.dart';
import '../../features/synchronization/data/sync_service.dart';
import '../../shared/widgets/common.dart';
import '../localization/l10n.dart';
import '../providers.dart';
import '../security/log_redactor.dart';
import '../services/haptics.dart';
import 'app_router.dart';

/// Adaptive navigation: bottom bar on phones, rail on tablets/landscape.
/// Also drives background work: drains the offline AI queue and syncs when
/// connectivity returns or the app resumes.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _backgroundWork());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _backgroundWork();
  }

  Future<void> _backgroundWork() async {
    if (!mounted || !ref.read(isOnlineProvider)) return;
    try {
      await ref.read(captureProcessorProvider).processPending();
      final ent = await ref.read(entitlementsProvider.future);
      if (ent.limits.cloudSync && ent.source == 'server') {
        await ref.read(syncControllerProvider.notifier).sync();
      }
    } catch (e) {
      LogRedactor.log('background work: $e');
    }
  }

  void _go(int i) {
    Haptics.selection();
    widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(isOnlineProvider, (prev, next) {
      if (prev == false && next == true) unawaited(_backgroundWork());
    });
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, l.navHome),
      (
        Icons.check_circle_outline_rounded,
        Icons.check_circle_rounded,
        l.navTasks,
      ),
      (
        Icons.calendar_today_outlined,
        Icons.calendar_today_rounded,
        l.navCalendar,
      ),
      (Icons.notes_outlined, Icons.notes_rounded, l.navNotes),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, l.navMore),
    ];
    final body = Column(
      children: [
        const SafeArea(bottom: false, child: OfflineBanner()),
        Expanded(child: widget.shell),
      ],
    );
    final fab = widget.shell.currentIndex == 0
        ? null
        : FloatingActionButton(
            heroTag: 'mic',
            tooltip: l.tapToSpeak,
            onPressed: () => context.push(Routes.record),
            child: const Icon(Icons.mic_rounded),
          );

    if (wide) {
      return Scaffold(
        floatingActionButton: fab,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: widget.shell.currentIndex,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: Icon(d.$1),
                    selectedIcon: Icon(d.$2),
                    label: Text(d.$3),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.shell.currentIndex,
        onDestinationSelected: _go,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.$1),
              selectedIcon: Icon(d.$2),
              label: d.$3,
            ),
        ],
      ),
    );
  }
}
