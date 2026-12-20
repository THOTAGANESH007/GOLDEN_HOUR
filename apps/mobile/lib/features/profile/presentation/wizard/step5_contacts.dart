import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/profile_models.dart';
import '../../../../core/localization/l10n.dart';
import '../widgets/add_contact_sheet.dart' show relationLabel;

class Step5Contacts extends StatefulWidget {
  final List<EmergencyContact> contacts;
  final ValueChanged<List<EmergencyContact>> onChanged;

  const Step5Contacts({
    super.key,
    required this.contacts,
    required this.onChanged,
  });

  @override
  State<Step5Contacts> createState() => _Step5ContactsState();
}

class _Step5ContactsState extends State<Step5Contacts> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _selectedRelation = 'Spouse';
  bool _whatsappEnabled = true;
  bool _notifyOnScan = true;

  static const List<String> relationOptions = [
    'Spouse',
    'Parent',
    'Child',
    'Sibling',
    'Friend',
    'Doctor',
    'Guardian',
    'Other',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _addContact() {
    if (widget.contacts.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.profileMaximum5EmergencyContactsAllowed),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final name = _nameController.text.trim();
    final rawPhone = _phoneController.text.trim();

    if (name.isEmpty || rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profilePleaseEnterContactNameAnd)),
      );
      return;
    }

    // Robust phone sanitization and E.164 normalization
    var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }

    String formattedPhone;
    if (digits.length == 10) {
      formattedPhone = '+91$digits';
    } else if (digits.length > 10) {
      formattedPhone = '+$digits';
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.authPleaseEnterAValid10),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final newContact = EmergencyContact(
      name: name,
      relation: _selectedRelation,
      phone: formattedPhone,
      whatsappEnabled: _whatsappEnabled,
      notifyOnScan: _notifyOnScan,
      sortOrder: widget.contacts.length,
    );

    setState(() {
      widget.onChanged([...widget.contacts, newContact]);
      _nameController.clear();
      _phoneController.clear();
    });
  }

  void _removeContact(int index) {
    setState(() {
      final updated = List<EmergencyContact>.from(widget.contacts)
        ..removeAt(index);
      widget.onChanged(updated);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canAddMore = widget.contacts.length < 5;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.contact_emergency_rounded,
                  color: AppColors.success,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.emergencyContacts,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.profileNotifiedImmediatelyWithGpsWhen,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Add contact card
          if (canAddMore)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.profileAddEmergencyContactWidgetContacts(
                          widget.contacts.length),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: context.l10n.profileContactName,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedRelation,
                            decoration: InputDecoration(
                              labelText: context.l10n.addContactRelation,
                              prefixIcon: const Icon(Icons.people_outline),
                            ),
                            items: relationOptions.map((r) {
                              return DropdownMenuItem(
                                  value: r,
                                  child: Text(relationLabel(context.l10n, r)));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedRelation = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: context.l10n.profilePhoneNumber,
                              hintText: '+919876543210',
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Toggles
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.profileWhatsappNotifications,
                          style: const TextStyle(fontSize: 14)),
                      subtitle: Text(
                        context.l10n.profileSendLocationHospitalAlertsVia,
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: _whatsappEnabled,
                      onChanged: (val) =>
                          setState(() => _whatsappEnabled = val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.profileNotifyImmediatelyOnScan,
                          style: const TextStyle(fontSize: 14)),
                      subtitle: Text(
                        context.l10n.profileTriggerSmsAndWhatsappAlert,
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: _notifyOnScan,
                      onChanged: (val) => setState(() => _notifyOnScan = val),
                    ),
                    const SizedBox(height: 12),

                    FilledButton.icon(
                      onPressed: _addContact,
                      icon: const Icon(Icons.person_add_rounded),
                      label: Text(context.l10n.profileAddContactToProfile),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.l10n.profileMaximumLimitReached5Contacts,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          if (widget.contacts.isNotEmpty) ...[
            Text(
              context.l10n.profileAddedContactsWidgetContactsLength(
                  widget.contacts.length),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.contacts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final c = widget.contacts[index];
                return Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.12),
                      child: Text(
                        c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            relationLabel(context.l10n, c.relation),
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(c.phone),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (c.whatsappEnabled)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.chat_bubble_outline,
                                        size: 14, color: AppColors.success),
                                    const SizedBox(width: 2),
                                    Text(context.l10n.contactsWhatsApp,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.success)),
                                  ],
                                ),
                              ),
                            if (c.notifyOnScan)
                              Row(
                                children: [
                                  const Icon(
                                      Icons.notifications_active_outlined,
                                      size: 14,
                                      color: AppColors.primary),
                                  const SizedBox(width: 2),
                                  Text(context.l10n.profileScanAlerts,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.primary)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.error),
                      onPressed: () => _removeContact(index),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
