import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wear/wear.dart';

import '../../../core/services/wearable_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/wearable_provider.dart';

/// Wear OS Companion & Watch Face Screen (Phase 1):
/// - Connection status indicator (Connected / Disconnected)
/// - Minimal watch face widget displaying QR code + Blood Group
/// - Hardware button press listener & SOS trigger
/// - Device pairing & registration flow
class WearableWatchScreen extends ConsumerStatefulWidget {
  const WearableWatchScreen({super.key});

  @override
  ConsumerState<WearableWatchScreen> createState() =>
      _WearableWatchScreenState();
}

class _WearableWatchScreenState extends ConsumerState<WearableWatchScreen> {
  final _focusNode = FocusNode();
  final _tokenController = TextEditingController();
  final _deviceNameController = TextEditingController(text: 'Wear OS Watch');
  String _selectedPlatform = 'wear_os';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(wearableNotifierProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _tokenController.dispose();
    _deviceNameController.dispose();
    super.dispose();
  }

  Future<void> _handleSos({String source = 'watch_ui'}) async {
    final result = await ref
        .read(wearableNotifierProvider.notifier)
        .triggerSos(triggerSource: source);
    if (!mounted) return;
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Wearable SOS sent to ${result.notifiedContacts} emergency contact(s).',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } else {
      final err = ref.read(wearableNotifierProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _showPairDialog() async {
    _tokenController.text =
        'wearos-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pair Wearable Device'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _deviceNameController,
                decoration: const InputDecoration(
                  labelText: 'Watch Name',
                  hintText: 'e.g. Pixel Watch 3',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tokenController,
                decoration: const InputDecoration(
                  labelText: 'Device Push Token',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedPlatform,
                decoration: const InputDecoration(labelText: 'Platform'),
                items: const [
                  DropdownMenuItem(value: 'wear_os', child: Text('Wear OS')),
                  DropdownMenuItem(
                    value: 'watch_os',
                    child: Text('Apple Watch (watchOS)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => _selectedPlatform = val);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Register Watch'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final ok = await ref.read(wearableNotifierProvider.notifier).registerWatch(
            token: _tokenController.text.trim(),
            platform: _selectedPlatform,
            deviceName: _deviceNameController.text.trim(),
          );
      if (mounted && ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wearable paired and synced with Golden Hour.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(wearableNotifierProvider);
    final wearableService = ref.watch(wearableServiceProvider);

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (KeyEvent event) {
        if (wearableService.isHardwareSosKey(event)) {
          _handleSos(source: 'hardware_button');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wearable & Watch Sync'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          actions: [
            IconButton(
              tooltip: 'Pair Watch',
              icon: const Icon(Icons.watch_rounded),
              onPressed: _showPairDialog,
            ),
          ],
        ),
        body: SafeArea(
          child: state.isLoading && state.summary == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ConnectionStatusBanner(
                        status: state.connectionStatus,
                        deviceCount: state.devices.length,
                        onPairTap: _showPairDialog,
                      ),
                      const SizedBox(height: 16),
                      MinimalWatchFaceWidget(
                        summary: state.summary,
                        shape: state.watchShape,
                        isAmbient: state.isAmbient,
                        isConnected: state.connectionStatus ==
                            WearableConnectionStatus.connected,
                        isTriggeringSos: state.isTriggeringSos,
                        onSosPressed: () => _handleSos(source: 'watch_button'),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Paired Wearables (${state.devices.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _showPairDialog,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Pair Watch'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (state.devices.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No Wear OS watch paired yet. Tap "Pair Watch" to link a watch for instant wrist QR display and hardware-button SOS alerts.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        )
                      else
                        ...state.devices.map(
                          (device) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.12),
                                child: const Icon(
                                  Icons.watch_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              title: Text(
                                device.deviceName ?? 'Wear OS Device',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${device.platform.toUpperCase()} • ${device.isActive ? 'Connected' : 'Disconnected'}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                ),
                                tooltip: 'Unpair Device',
                                onPressed: () => ref
                                    .read(wearableNotifierProvider.notifier)
                                    .removeDevice(device.id),
                              ),
                            ),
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

class _ConnectionStatusBanner extends StatelessWidget {
  final WearableConnectionStatus status;
  final int deviceCount;
  final VoidCallback onPairTap;

  const _ConnectionStatusBanner({
    required this.status,
    required this.deviceCount,
    required this.onPairTap,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = status == WearableConnectionStatus.connected;
    final isConnecting = status == WearableConnectionStatus.connecting;

    final color = isConnected
        ? AppColors.success
        : (isConnecting ? AppColors.secondary : AppColors.error);
    final label = isConnected
        ? 'Watch Connected ($deviceCount active)'
        : (isConnecting ? 'Connecting to Watch…' : 'Watch Disconnected');

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            if (!isConnected)
              TextButton(
                onPressed: onPairTap,
                child: const Text('Connect'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Minimal Wear OS watch face widget displaying Blood Group, QR code,
/// connection indicator, and quick SOS trigger button.
class MinimalWatchFaceWidget extends StatelessWidget {
  final WearableProfileSummary? summary;
  final WearShape shape;
  final bool isAmbient;
  final bool isConnected;
  final bool isTriggeringSos;
  final VoidCallback onSosPressed;

  const MinimalWatchFaceWidget({
    super.key,
    required this.summary,
    this.shape = WearShape.round,
    this.isAmbient = false,
    required this.isConnected,
    required this.isTriggeringSos,
    required this.onSosPressed,
  });

  @override
  Widget build(BuildContext context) {
    final qrData = summary?.qrUrl.isNotEmpty == true
        ? summary!.qrUrl
        : 'https://goldenhr.ganeshthota656.workers.dev/p/DEMO';
    final bloodGroup = summary?.bloodGroup ?? '--';
    final isRound = shape == WearShape.round;

    return Center(
      child: Container(
        width: 260,
        height: 260,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isAmbient ? Colors.black : const Color(0xFF111827),
          shape: isRound ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isRound ? null : BorderRadius.circular(28),
          border: Border.all(
            color: isConnected ? AppColors.success : Colors.grey.shade700,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: isConnected ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'BLOOD: $bloodGroup',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: QrImageView(
                data: qrData,
                size: 104,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: isTriggeringSos ? null : onSosPressed,
                icon: isTriggeringSos
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.sos_rounded, size: 18),
                label: const Text(
                  'SOS ALERT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
