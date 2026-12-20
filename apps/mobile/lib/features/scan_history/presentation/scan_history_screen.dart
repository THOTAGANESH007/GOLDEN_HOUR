import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../domain/scan_history_provider.dart';
import 'widgets/scan_history_widgets.dart';
import '../../../core/localization/l10n.dart';

/// Every time the user's QR was scanned, newest first, loaded page by page.
class ScanHistoryScreen extends ConsumerStatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  ConsumerState<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends ConsumerState<ScanHistoryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  /// Loads the next page when the list is within 200 px of the end.
  void _onScroll() {
    final p = _scrollController.position;
    if (p.pixels >= p.maxScrollExtent - 200) {
      ref.read(scanHistoryNotifierProvider.notifier).loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      ref.read(scanHistoryNotifierProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanHistoryNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.scanHistoryEmergencyScanHistory),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: context.l10n.nearbyRefresh,
            onPressed: _refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScanSummaryCard(state: state),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.history_toggle_off_rounded,
                              size: 18, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              context.l10n
                                  .scanHistoryAllActivityStateTotalcount(
                                      state.totalCount),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              if (state.isLoading && state.items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateWidget(
                    icon: Icons.qr_code_2_rounded,
                    title: context.l10n.scanHistoryNoEmergencyScansYet,
                    description: context.l10n.scanHistoryYourEmergencyQrCodeHas,
                    buttonLabel: context.l10n.scanHistoryViewMyEmergencyQr,
                    buttonIcon: Icons.qr_code_rounded,
                    onButtonPressed: () => context.push('/qr'),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.builder(
                    itemCount: state.items.length,
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      return ScanHistoryCard(
                        item: item,
                        // Pass the item along so the detail opens instantly.
                        onTap: () => context.push(
                          '/scan-history/detail?id=${Uri.encodeQueryComponent(item.id)}',
                          extra: item,
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: state.isLoadingMore
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : const SizedBox(height: 32),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
