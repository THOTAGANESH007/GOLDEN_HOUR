import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/sos_provider.dart';

class SosActiveScreen extends ConsumerStatefulWidget {
  const SosActiveScreen({super.key});

  @override
  ConsumerState<SosActiveScreen> createState() => _SosActiveScreenState();
}

class _SosActiveScreenState extends ConsumerState<SosActiveScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final sosState = ref.watch(sosNotifierProvider);
    final activeEvent = sosState.activeEvent;
    final isCancelled = activeEvent?.status == 'cancelled';

    return Scaffold(
      backgroundColor: const Color(0xFF7F1D1D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'SOS EMERGENCY ACTIVE',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  const SizedBox(height: 12),
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 136,
                      height: 136,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 3,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.emergency_share_rounded,
                          color: Colors.white,
                          size: 62,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isCancelled
                        ? 'SOS Cancelled (False Alarm)'
                        : 'Emergency Contacts Notified',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Active duration: ${_formatDuration(sosState.elapsedSeconds)}',
                    key: const Key('sos_live_timer'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                activeEvent?.lat != null &&
                                        activeEvent?.lon != null
                                    ? 'GPS: ${activeEvent!.lat!.toStringAsFixed(4)}, ${activeEvent.lon!.toStringAsFixed(4)}'
                                    : 'GPS location dispatched with alert',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              sosState.isAlarmPlaying
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              color: Colors.white70,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              sosState.isAlarmPlaying
                                  ? 'Loud SOS beacon alarm active'
                                  : 'Alarm muted',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (sosState.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      sosState.errorMessage!,
                      style: const TextStyle(color: Colors.amberAccent),
                    ),
                  ],
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sosState.isAlarmPlaying)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => ref
                            .read(sosNotifierProvider.notifier)
                            .stopAlarmSound(),
                        icon: const Icon(Icons.volume_off_rounded),
                        label: const Text('Mute Alarm Sound'),
                      ),
                    ),
                  ElevatedButton.icon(
                    key: const Key('sos_cancel_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: (sosState.canCancelWithinGrace &&
                            !sosState.isCancelling)
                        ? () async {
                            final ok = await ref
                                .read(sosNotifierProvider.notifier)
                                .cancelSos();
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'SOS cancelled — false alarm sent to contacts',
                                  ),
                                ),
                              );
                              if (Navigator.of(context).canPop()) {
                                context.pop();
                              }
                            }
                          }
                        : null,
                    icon: const Icon(Icons.cancel_rounded),
                    label: Text(
                      sosState.canCancelWithinGrace
                          ? 'Cancel SOS (${sosState.graceSecondsRemaining}s left)'
                          : 'Grace Window Closed — Help En Route',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

