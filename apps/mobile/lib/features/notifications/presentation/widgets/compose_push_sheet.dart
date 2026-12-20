import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/notification_models.dart';
import '../../domain/notification_provider.dart';

/// Opens the sheet to compose and send a test FCM push notification.
Future<void> showComposePushSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _ComposePushSheet(),
  );
}

class _ComposePushSheet extends ConsumerStatefulWidget {
  const _ComposePushSheet();

  @override
  ConsumerState<_ComposePushSheet> createState() => _ComposePushSheetState();
}

class _ComposePushSheetState extends ConsumerState<_ComposePushSheet> {
  static const _categories = [
    (NotificationCategory.emergencySos, '🚨 Emergency SOS'),
    (NotificationCategory.safetyTip, '💡 Safety Tip'),
    (NotificationCategory.radarAlert, '📡 Radar Alert'),
    (NotificationCategory.appUpdate, '📢 App Update'),
  ];

  final _title =
      TextEditingController(text: '🚨 Emergency Alert — Immediate Action');
  final _body = TextEditingController(
      text: 'Safety profile was accessed. Tap to review scene coordinates.');
  String _category = NotificationCategory.emergencySos;
  bool _dataOnly = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(notificationNotifierProvider.notifier);
    final title = _title.text.trim();
    final body = _body.text.trim();
    Navigator.pop(context);

    final res = await notifier.dispatchPush(
      title: title,
      body: body,
      category: _category,
      isDataOnly: _dataOnly,
    );
    if (res != null) {
      messenger.showSnackBar(
        SnackBar(
            content: Text('Push dispatched! (${res.successCount} delivered)')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Compose Push Notification',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Notification Category:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in _categories)
                  ChoiceChip(
                    label: Text(label),
                    selected: _category == value,
                    onSelected: (v) {
                      if (v) setState(() => _category = value);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _body,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Message Body',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Data-Only (Silent Background Sync)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text(
                'Routes data packet directly to background handler without top banner.',
                style: TextStyle(fontSize: 11),
              ),
              value: _dataOnly,
              onChanged: (v) => setState(() => _dataOnly = v),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _send,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Dispatch Push Notification'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
