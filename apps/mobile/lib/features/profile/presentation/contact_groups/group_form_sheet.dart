import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/profile_models.dart';
import '../../domain/profile_provider.dart';
import '../../../../core/localization/l10n.dart';

/// Opens the sheet to create a safety group, or edit [group] when given.
Future<void> showGroupFormSheet(BuildContext context, {ContactGroup? group}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GroupFormSheet(group: group),
  );
}

class _GroupFormSheet extends ConsumerStatefulWidget {
  const _GroupFormSheet({this.group});

  final ContactGroup? group;

  @override
  ConsumerState<_GroupFormSheet> createState() => _GroupFormSheetState();
}

class _GroupFormSheetState extends ConsumerState<_GroupFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.group?.name ?? '');
  late final _description =
      TextEditingController(text: widget.group?.description ?? '');

  bool get _isEditing => widget.group != null;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(profileNotifierProvider.notifier);
    final name = _name.text.trim();
    final description = _description.text.trim();
    Navigator.of(context).pop();

    final ok = _isEditing
        ? await notifier.updateContactGroup(widget.group!.id,
            name: name, description: description)
        : await notifier.createContactGroup(name, description: description);

    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? (_isEditing ? l.groupUpdated : l.groupCreated)
            : l.profileFailedToSaveGroup),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing
                        ? context.l10n.profileEditSafetyGroup
                        : context.l10n.profileNewSafetyGroup,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.l10n.profileGroupName,
                  hintText: context.l10n.profileEGFamilyWorkplaceNeighbors,
                  prefixIcon: const Icon(Icons.group_work_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? context.l10n.groupNameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                decoration: InputDecoration(
                  labelText: context.l10n.profileDescriptionOptional,
                  hintText: context.l10n.profileEGPrimaryFamilyContacts,
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(_isEditing
                      ? context.l10n.profileSaveChanges
                      : context.l10n.profileCreateGroup),
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
