import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_processing/presentation/processing_screen.dart';
import '../../features/ai_processing/presentation/review_screen.dart';
import '../../features/authentication/presentation/auth_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/notes/presentation/note_editor_screen.dart';
import '../../features/notes/presentation/notes_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/recording/presentation/manual_input_screen.dart';
import '../../features/recording/presentation/recording_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/settings/presentation/more_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transcription/presentation/transcription_settings_screen.dart';
import '../../features/shopping/presentation/shopping_screens.dart';
import '../../features/statistics/presentation/statistics_screen.dart';
import '../../features/subscriptions/presentation/paywall_screen.dart';
import '../../features/tasks/presentation/task_detail_screen.dart';
import '../../features/tasks/presentation/tasks_screen.dart';
import 'app_shell.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const auth = '/auth';
  static const home = '/home';
  static const tasks = '/tasks';
  static const calendar = '/calendar';
  static const notes = '/notes';
  static const more = '/more';
  static const record = '/record';
  static const type = '/type';
  static const reminders = '/reminders';
  static const shopping = '/shopping';
  static const history = '/history';
  static const search = '/search';
  static const stats = '/stats';
  static const paywall = '/paywall';
  static const settings = '/settings';
  static const transcriptionSettings = '/settings/transcription';

  static String process(String id) => '/process/$id';
  static String review(String id) => '/review/$id';
  static String task(String id) => '/tasks/$id';
  static String note(String id) => '/notes/$id';
  static String shoppingList(String id) => '/shopping/$id';
  static String capture(String id) => '/history/$id';
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Fade+slide transition; instant when the OS asks to reduce motion.
CustomTransitionPage<void> _page(
  GoRouterState state,
  Widget child, {
  bool modal = false,
}) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  fullscreenDialog: modal,
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: Offset(0, modal ? 0.06 : 0.02),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

final routerProvider = Provider<GoRouter>((ref) {
  GoRoute r(
    String path,
    Widget Function(GoRouterState s) b, {
    bool modal = false,
  }) => GoRoute(
    path: path,
    parentNavigatorKey: rootNavigatorKey,
    pageBuilder: (c, s) => _page(s, b(s), modal: modal),
  );

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    routes: [
      r(Routes.splash, (_) => const SplashScreen()),
      r(Routes.onboarding, (_) => const OnboardingScreen()),
      r(Routes.auth, (_) => const AuthScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.tasks,
                builder: (_, _) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.calendar,
                builder: (_, _) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.notes,
                builder: (_, _) => const NotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.more, builder: (_, _) => const MoreScreen()),
            ],
          ),
        ],
      ),
      r(Routes.record, (_) => const RecordingScreen(), modal: true),
      r(
        Routes.type,
        (s) => ManualInputScreen(initialText: s.uri.queryParameters['text']),
        modal: true,
      ),
      r(
        '/process/:id',
        (s) => ProcessingScreen(captureId: s.pathParameters['id']!),
      ),
      r('/review/:id', (s) => ReviewScreen(captureId: s.pathParameters['id']!)),
      r('/tasks/:id', (s) => TaskDetailScreen(taskId: s.pathParameters['id']!)),
      r('/notes/:id', (s) => NoteEditorScreen(noteId: s.pathParameters['id']!)),
      r(Routes.reminders, (_) => const RemindersScreen()),
      r(Routes.shopping, (_) => const ShoppingListsScreen()),
      r(
        '/shopping/:id',
        (s) => ShoppingListScreen(listId: s.pathParameters['id']!),
      ),
      r(Routes.history, (_) => const HistoryScreen()),
      r(
        '/history/:id',
        (s) => CaptureDetailScreen(captureId: s.pathParameters['id']!),
      ),
      r(Routes.search, (_) => const SearchScreen()),
      r(Routes.stats, (_) => const StatisticsScreen()),
      r(Routes.paywall, (_) => const PaywallScreen(), modal: true),
      r(Routes.settings, (_) => const SettingsScreen()),
      r(
        Routes.transcriptionSettings,
        (_) => const TranscriptionSettingsScreen(),
      ),
    ],
  );
});
