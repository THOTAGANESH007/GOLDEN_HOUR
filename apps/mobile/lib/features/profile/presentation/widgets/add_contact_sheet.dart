import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/l10n.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../data/profile_models.dart';
import '../../domain/profile_provider.dart';

/// Most contacts a user can have (enforced by the backend too).
const int maxEmergencyContacts = 5;

/// Relationship values as stored on the backend, in display order.
const List<String> contactRelations = [
  'Spouse',
  'Parent',
  'Child',
  'Sibling',
  'Friend',
  'Doctor',
  'Guardian',
  'Other',
];

/// Translated label for a stored relationship value.
String relationLabel(AppLocalizations l, String relation) => switch (relation) {
      'Spouse' => l.relationSpouse,
      'Parent' => l.relationParent,
      'Child' => l.relationChild,
      'Sibling' => l.relationSibling,
      'Friend' => l.relationFriend,
      'Doctor' => l.relationDoctor,
      'Guardian' => l.relationGuardian,
      'Other' => l.relationOther,
      _ => relation,
    };

/// Turns what the user typed into an E.164 number, or null if it isn't valid.
///
/// 10 digits are treated as an Indian mobile number (+91). A leading `0`
/// (trunk prefix) or `00` (international prefix) is dropped; longer numbers
/// are assumed to already include a country code.
String? normalizePhoneNumber(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  } else if (digits.startsWith('0') && digits.length == 11) {
    digits = digits.substring(1);
  }
  if (digits.length == 10) return '+91$digits';
  if (digits.length > 10 && digits.length <= 15) return '+$digits';
  return null;
}

/// Opens the "Add emergency contact" bottom sheet.
Future<void> showAddContactSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const _AddContactSheet(),
  );
}

class _AddContactSheet extends ConsumerStatefulWidget {
  const _AddContactSheet();

  @override
  ConsumerState<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends ConsumerState<_AddContactSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _relation = contactRelations.first;
  bool _whatsapp = true;
  bool _notifyOnScan = true;
  bool _saving = false;
  String? _nameError;
  String? _phoneError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final name = _name.text.trim();
    final rawPhone = _phone.text.trim();
    final phone = normalizePhoneNumber(rawPhone);

    setState(() {
      _nameError = name.isEmpty ? l.addContactMissingFields : null;
      _phoneError = rawPhone.isEmpty
          ? l.addContactMissingFields
          : (phone == null ? l.addContactInvalidPhone : null);
    });
    if (_nameError != null || _phoneError != null) return;

    setState(() => _saving = true);
    final ok =
        await ref.read(profileNotifierProvider.notifier).addEmergencyContact(
              EmergencyContact(
                name: name,
                relation: _relation,
                phone: phone!,
                whatsappEnabled: _whatsapp,
                notifyOnScan: _notifyOnScan,
              ),
            );
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(l.addContactAdded(name))));
    } else {
      setState(() => _saving = false);
      final err = ref.read(profileNotifierProvider).errorMessage;
      messenger
          .showSnackBar(SnackBar(content: Text(err ?? l.addContactFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        0,
        AppSpacing.gutter,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.addContactTitle, style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l.addContactSubtitle,
              style: context.text.bodyMedium
                  ?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: const Key('add_contact_name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(
                labelText: l.addContactName,
                hintText: l.addContactNameHint,
                prefixIcon: const Icon(Icons.person_outline_rounded),
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('add_contact_phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: InputDecoration(
                labelText: l.addContactPhone,
                hintText: l.addContactPhoneHint,
                prefixIcon: const Icon(Icons.phone_outlined),
                errorText: _phoneError,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _relation,
              decoration: InputDecoration(
                labelText: l.addContactRelation,
                prefixIcon: const Icon(Icons.people_outline_rounded),
              ),
              items: [
                for (final r in contactRelations)
                  DropdownMenuItem(value: r, child: Text(relationLabel(l, r))),
              ],
              onChanged: (v) => setState(() => _relation = v ?? _relation),
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.addContactWhatsapp),
              subtitle: Text(l.addContactWhatsappSubtitle),
              value: _whatsapp,
              onChanged: (v) => setState(() => _whatsapp = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.addContactScanAlerts),
              subtitle: Text(l.addContactScanAlertsSubtitle),
              value: _notifyOnScan,
              onChanged: (v) => setState(() => _notifyOnScan = v),
            ),
            const SizedBox(height: AppSpacing.md),
            GoldenButton(
              key: const Key('add_contact_save'),
              label: l.addContactSave,
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
