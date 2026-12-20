import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/guidance_models.dart';
import '../domain/guidance_provider.dart';
import '../../../core/localization/l10n.dart';

class AiGuidanceScreen extends ConsumerStatefulWidget {
  const AiGuidanceScreen({super.key});

  @override
  ConsumerState<AiGuidanceScreen> createState() => _AiGuidanceScreenState();
}

class _AiGuidanceScreenState extends ConsumerState<AiGuidanceScreen> {
  final _controller = TextEditingController();

  /// Example situations the user can tap to fill the prompt.
  static List<String> _quickSituations(AppLocalizations l) => [
        l.aiPromptBleeding,
        l.aiPromptBurn,
        l.aiPromptChoking,
        l.aiPromptFainted,
      ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    await ref
        .read(guidanceNotifierProvider.notifier)
        .requestGuidance(_controller.text);
  }

  Future<void> _callEmergency() async {
    final uri = Uri.parse('tel:112');
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(guidanceNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.aiGuidanceAiEmergencyGuidance),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Always-visible Emergency Safety Disclaimer banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.aiGuidanceEmergencySafetyDisclaimer,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Flexible(
                          child: TextButton.icon(
                            onPressed: _callEmergency,
                            icon: const Icon(Icons.call_rounded, size: 16),
                            label: Text(context.l10n.aiGuidanceCall112),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 32),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.aiGuidanceAiSuggestionsProvideFirstAid,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Text(
                context.l10n.aiGuidanceDescribeTheEmergencySituation,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                maxLines: 3,
                maxLength: 1000,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: context.l10n.aiGuidanceEGMotorbikeFallDeep,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _quickSituations(context.l10n).map((preset) {
                  return ActionChip(
                    label: Text(preset, style: const TextStyle(fontSize: 12)),
                    onPressed: state.isLoading
                        ? null
                        : () {
                            _controller.text = preset;
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: state.isLoading ? null : _submit,
                icon: state.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  state.isLoading
                      ? context.l10n.aiGuidanceGeneratingSafetySteps
                      : context.l10n.aiGuidanceGetEmergencyGuidance,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),

              if (state.isLoading) ...[
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(context
                            .l10n.aiGuidanceAnalyzingEmergencySituationSafely),
                      ],
                    ),
                  ),
                ),
              ],

              if (state.errorMessage != null && !state.isLoading) ...[
                const SizedBox(height: 16),
                Card(
                  color: AppColors.error.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ),
              ],

              if (state.guidance != null && !state.isLoading) ...[
                const SizedBox(height: 20),
                _GuidanceResultsView(guidance: state.guidance!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GuidanceResultsView extends StatelessWidget {
  final AiGuidanceResponse guidance;

  const _GuidanceResultsView({required this.guidance});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.medical_information_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.aiGuidanceSituationalSummary,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        guidance.isFallback
                            ? context.l10n.aiGuidanceOfflineProtocol
                            : 'Gemini AI',
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(guidance.summary, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.aiGuidanceImmediateFirstAidSteps,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...guidance.steps.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 11,
                              backgroundColor: AppColors.primary,
                              child: Text(
                                '${entry.key + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        if (guidance.warningSigns.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.aiGuidanceWarningSignsToWatch,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...guidance.warningSigns.map(
                    (sign) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ',
                              style: TextStyle(color: AppColors.error)),
                          Expanded(child: Text(sign)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
