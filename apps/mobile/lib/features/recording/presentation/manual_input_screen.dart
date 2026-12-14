import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/plan_limits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/common.dart';
import '../data/capture_repository.dart';

/// Typed alternative to voice. Goes through the same extraction + review
/// pipeline as recordings.
class ManualInputScreen extends ConsumerStatefulWidget {
  const ManualInputScreen({super.key, this.initialText});
  final String? initialText;

  @override
  ConsumerState<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends ConsumerState<ManualInputScreen> {
  late final _c = TextEditingController(text: widget.initialText ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _c.text.trim();
    if (text.isEmpty) return;
    final id = await ref
        .read(captureRepositoryProvider)
        .create(
          inputType: 'text',
          transcript: text,
          timezone: ref.read(timezoneNameProvider),
        );
    unawaited(ref.read(analyticsProvider).log(AnalyticsEvent.manualInputUsed));
    if (mounted) context.pushReplacement(Routes.process(id));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(l.manualTitle),
      ),
      body: SafeArea(
        child: ConstrainedContent(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    autofocus: true,
                    maxLines: null,
                    expands: true,
                    maxLength: AppConstants.maxManualInputChars,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(hintText: l.manualHint),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: Space.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _c.text.trim().isEmpty ? null : _submit,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(l.organize),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
