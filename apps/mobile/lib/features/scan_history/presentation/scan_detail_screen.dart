import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/widgets.dart';
import '../data/scan_models.dart';
import '../domain/scan_history_provider.dart';
import 'widgets/false_alarm_section.dart';
import 'widgets/scan_detail_sections.dart';
import '../../../core/localization/l10n.dart';

/// One emergency QR scan: status, responder, location, which alerts were
/// sent, and the false-alarm action.
class ScanDetailScreen extends ConsumerStatefulWidget {
  const ScanDetailScreen({
    super.key,
    this.initialEvent,
    required this.scanId,
  });

  final ScanHistoryItem? initialEvent;
  final String scanId;

  @override
  ConsumerState<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends ConsumerState<ScanDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(scanHistoryNotifierProvider.notifier);
      if (widget.initialEvent != null) {
        notifier.selectEvent(widget.initialEvent!);
      }
      notifier.loadDetail(widget.scanId);
    });
  }

  void _reload() =>
      ref.read(scanHistoryNotifierProvider.notifier).loadDetail(widget.scanId);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanHistoryNotifierProvider);
    final event = state.selectedEvent ?? widget.initialEvent;

    final Widget body;
    if (event == null) {
      body = state.isLoadingDetail
          ? const Center(child: CircularProgressIndicator())
          : ErrorViewWidget(
              message: state.errorMessage ??
                  context.l10n.scanHistoryScanEventNotFound,
              onRetry: _reload,
            );
    } else {
      body = SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScanStatusBanner(event: event),
            const SizedBox(height: 16),
            ResponderInfoCard(event: event),
            const SizedBox(height: 16),
            IncidentLocationCard(event: event),
            const SizedBox(height: 16),
            DispatchStatusCard(event: event),
            const SizedBox(height: 24),
            FalseAlarmSection(event: event),
            const SizedBox(height: 32),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.scanHistoryScanEventDetails),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: context.l10n.nearbyRefresh,
            onPressed: _reload,
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}
