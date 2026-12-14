import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/constants/plan_limits.dart';
import '../../../core/providers.dart';
import '../../../core/services/settings_controller.dart';
import '../../authentication/data/auth_repository.dart';

class Entitlements {
  const Entitlements({
    required this.limits,
    required this.recordingsUsed,
    required this.audioSecondsUsed,
    required this.source,
    this.expiresAt,
    this.willRenew,
  });

  final PlanLimits limits;
  final int recordingsUsed;
  final int audioSecondsUsed;
  final DateTime? expiresAt;
  final bool? willRenew;

  /// `server` (authoritative), `demo` (local preview, no backend) or
  /// `fallback` (server unreachable: assume Free; never grants Pro).
  final String source;

  bool get isPro => limits.isPro;
  int get recordingsLeft => (limits.monthlyRecordings - recordingsUsed).clamp(
    0,
    limits.monthlyRecordings,
  );
}

final entitlementsProvider =
    AsyncNotifierProvider<EntitlementsController, Entitlements>(
      EntitlementsController.new,
    );

class EntitlementsController extends AsyncNotifier<Entitlements> {
  @override
  Future<Entitlements> build() async {
    final config = ref.watch(appConfigProvider);
    final user = ref.watch(currentUserProvider);
    if (!config.hasBackend) {
      final demoPro = ref.watch(
        settingsProvider.select((s) => s.demoProOverride),
      );
      return Entitlements(
        limits: demoPro ? PlanLimits.pro : PlanLimits.free,
        recordingsUsed: await _localMonthlyVoiceCaptures(),
        audioSecondsUsed: 0,
        source: 'demo',
      );
    }
    if (user == null) {
      return const Entitlements(
        limits: PlanLimits.free,
        recordingsUsed: 0,
        audioSecondsUsed: 0,
        source: 'fallback',
      );
    }
    try {
      final data = await sb.Supabase.instance.client.rpc('get_my_entitlements');
      final json = Map<String, dynamic>.from(data as Map);
      return Entitlements(
        limits: PlanLimits.fromJson(json),
        recordingsUsed: (json['recordings_used'] as num?)?.toInt() ?? 0,
        audioSecondsUsed: (json['audio_seconds_used'] as num?)?.toInt() ?? 0,
        expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? ''),
        willRenew: json['will_renew'] as bool?,
        source: 'server',
      );
    } catch (_) {
      // Never assume Pro when the server can't confirm it.
      return const Entitlements(
        limits: PlanLimits.free,
        recordingsUsed: 0,
        audioSecondsUsed: 0,
        source: 'fallback',
      );
    }
  }

  Future<int> _localMonthlyVoiceCaptures() async {
    final db = ref.read(databaseProvider);
    final now = ref.read(clockProvider)();
    final start = DateTime(now.year, now.month);
    final rows =
        await (db.select(db.captures)..where(
              (c) =>
                  c.inputType.equals('voice') &
                  c.recordedAt.isBiggerOrEqualValue(start),
            ))
            .get();
    return rows.length;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}
