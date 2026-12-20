import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/sos_provider.dart';
import '../../../core/localization/l10n.dart';

class SosButtonWidget extends ConsumerStatefulWidget {
  final Duration holdDuration;
  final VoidCallback? onActivated;

  const SosButtonWidget({
    super.key,
    this.holdDuration = const Duration(seconds: 3),
    this.onActivated,
  });

  @override
  ConsumerState<SosButtonWidget> createState() => _SosButtonWidgetState();
}

class _SosButtonWidgetState extends ConsumerState<SosButtonWidget> {
  static const Duration _tickInterval = Duration(milliseconds: 50);

  Timer? _holdTimer;
  Duration _elapsed = Duration.zero;
  int _lastHapticSecond = -1;
  bool _isHolding = false;
  bool _triggeredInCurrentHold = false;

  void _startHold() {
    if (_isHolding) return;
    _holdTimer?.cancel();
    setState(() {
      _isHolding = true;
      _elapsed = Duration.zero;
      _lastHapticSecond = -1;
      _triggeredInCurrentHold = false;
    });
    HapticFeedback.mediumImpact();

    _holdTimer = Timer.periodic(_tickInterval, (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final nextElapsed = _elapsed + _tickInterval;
      final totalSeconds = widget.holdDuration.inSeconds;
      final remainingSeconds =
          (widget.holdDuration - nextElapsed).inSeconds + 1;

      if (remainingSeconds != _lastHapticSecond &&
          remainingSeconds > 0 &&
          remainingSeconds <= totalSeconds) {
        _lastHapticSecond = remainingSeconds;
        HapticFeedback.heavyImpact();
      }

      if (nextElapsed >= widget.holdDuration && !_triggeredInCurrentHold) {
        _triggeredInCurrentHold = true;
        timer.cancel();
        setState(() {
          _isHolding = false;
          _elapsed = Duration.zero;
        });
        await _activateSos();
        return;
      }

      setState(() {
        _elapsed = nextElapsed;
      });
    });
  }

  void _endHold({bool released = true}) {
    if (!_isHolding) return;
    final wasShortTap = released &&
        !_triggeredInCurrentHold &&
        _elapsed < const Duration(milliseconds: 500);

    _holdTimer?.cancel();
    setState(() {
      _isHolding = false;
      _elapsed = Duration.zero;
    });

    if (wasShortTap && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.sosHoldSosButtonFor3),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _activateSos() async {
    final triggered = await ref.read(sosNotifierProvider.notifier).triggerSos();
    if (!mounted) return;
    if (triggered) {
      if (widget.onActivated != null) {
        widget.onActivated!();
      } else {
        context.push('/sos-active');
      }
    } else {
      final err = ref.read(sosNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? context.l10n.sosFailedToTriggerSosAlert),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTriggering =
        ref.watch(sosNotifierProvider.select((s) => s.isTriggering));
    final progress = widget.holdDuration.inMilliseconds > 0
        ? (_elapsed.inMilliseconds / widget.holdDuration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;
    final countdownSec =
        ((widget.holdDuration - _elapsed).inMilliseconds / 1000.0)
            .ceil()
            .clamp(1, widget.holdDuration.inSeconds);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_isHolding)
          Container(
            key: const Key('sos_countdown_overlay'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.error,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.error.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              context.l10n.sosActivatingSosInCountdownsecS(countdownSec),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        Semantics(
          button: true,
          label: context.l10n.sosEmergencySosPanicButtonHold,
          child: Listener(
            key: const Key('sos_panic_button'),
            onPointerDown: (_) => _startHold(),
            onPointerUp: (_) => _endHold(released: true),
            onPointerCancel: (_) => _endHold(released: false),
            child: Material(
              elevation: 8,
              shape: const CircleBorder(),
              color: AppColors.error,
              child: SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_isHolding)
                      SizedBox(
                        width: 66,
                        height: 66,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 4,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    if (isTriggering)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    else
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.sos_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.sosHold3s,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
