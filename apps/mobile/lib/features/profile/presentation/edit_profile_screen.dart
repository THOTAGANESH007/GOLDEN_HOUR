import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/profile_models.dart';
import '../domain/profile_provider.dart';
import 'edit_profile/form_parts.dart';
import 'edit_profile/profile_photo_editor.dart';
import 'widgets/profile_labels.dart';
import '../../../core/localization/l10n.dart';

/// Edit personal details, blood group, organ donor status, surgeries,
/// implants and the primary physician. (Allergies, conditions and
/// medications are edited in the medical setup wizard.)
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, this.photoPickerOverride});

  /// Replaces the real photo picker + cropper (used by tests).
  final PhotoPicker? photoPickerOverride;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  static const bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown', //
  ];

  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _age = TextEditingController();
  final _doctorName = TextEditingController();
  final _doctorPhone = TextEditingController();

  String? _gender;
  String? _bloodGroup;
  List<String> _pastSurgeries = [];
  List<String> _implants = [];
  bool _isOrganDonor = false;

  // Kept from the loaded profile and sent back unchanged on save.
  List<String> _allergies = [];
  List<String> _conditions = [];
  List<MedicationItem> _medications = [];

  bool _initialized = false;

  @override
  void dispose() {
    _fullName.dispose();
    _age.dispose();
    _doctorName.dispose();
    _doctorPhone.dispose();
    super.dispose();
  }

  /// Copies the profile into the form once, the first time it is available.
  void _initFrom(PatientProfile p) {
    if (_initialized) return;
    _fullName.text = p.fullName ?? '';
    _age.text = p.age?.toString() ?? '';
    _gender = p.gender;
    _bloodGroup = p.bloodGroup;
    _allergies = List.of(p.allergies);
    _conditions = List.of(p.chronicConditions);
    _medications = List.of(p.medications);
    _pastSurgeries = List.of(p.pastSurgeries);
    _implants = List.of(p.implants);
    _isOrganDonor = p.isOrganDonor;
    _doctorName.text = p.doctorName ?? '';
    _doctorPhone.text = p.doctorPhone ?? '';
    _initialized = true;
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_age.text.trim());
    final ok = await ref.read(profileNotifierProvider.notifier).updateProfile({
      'full_name': _fullName.text.trim(),
      if (age != null) 'age': age,
      'gender': _gender,
      'blood_group': _bloodGroup,
      'allergies': _allergies,
      'chronic_conditions': _conditions,
      'medications': _medications.map((m) => m.toJson()).toList(),
      'past_surgeries': _pastSurgeries,
      'implants': _implants,
      'is_organ_donor': _isOrganDonor,
      'doctor_name': _doctorName.text.trim(),
      'doctor_phone': _doctorPhone.text.trim(),
    });
    if (!mounted) return;

    final err = ref.read(profileNotifierProvider).errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? l.profileProfileUpdatedSuccessfully
            : (err ?? l.profileUpdateFailed)),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
    if (ok && context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileNotifierProvider.select((s) => s.profile));
    if (profile != null) _initFrom(profile);
    final isSaving =
        ref.watch(profileNotifierProvider.select((s) => s.isSaving));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.profileEditPatientProfile),
        actions: [
          TextButton(
            onPressed: isSaving ? null : _save,
            child: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.save,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProfilePhotoEditor(pickerOverride: widget.photoPickerOverride),
                const SizedBox(height: 20),
                FormSection(
                  title: context.l10n.profilePersonalInformation,
                  icon: Icons.person_rounded,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _fullName,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: context.l10n.profileFullLegalName,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? context.l10n.profileFullNameRequired
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _age,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration: InputDecoration(
                                labelText: context.l10n.profileAgeYears,
                                prefixIcon: const Icon(Icons.cake_outlined),
                                hintText: context.l10n.profileAgeHint,
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return null;
                                final n = int.tryParse(v);
                                return (n == null || n < 0 || n > 130)
                                    ? context.l10n.profileValidAge
                                    : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _gender,
                              decoration: InputDecoration(
                                labelText: context.l10n.profileGender,
                                prefixIcon: const Icon(Icons.people_outline),
                              ),
                              items: [
                                for (final g in genderOptions)
                                  DropdownMenuItem(
                                      value: g,
                                      child:
                                          Text(genderLabel(context.l10n, g))),
                              ],
                              onChanged: (v) => setState(() => _gender = v),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FormSection(
                  title: context.l10n.profileEmergencyMedicalInfo,
                  icon: Icons.medical_services_rounded,
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _bloodGroup,
                        decoration: InputDecoration(
                          labelText: context.l10n.wizardStepBloodGroup,
                          prefixIcon: const Icon(Icons.bloodtype_rounded,
                              color: AppColors.primary),
                        ),
                        items: [
                          for (final b in bloodGroups)
                            DropdownMenuItem(value: b, child: Text(b)),
                        ],
                        onChanged: (v) => setState(() => _bloodGroup = v),
                      ),
                      const SizedBox(height: 16),
                      OrganDonorTile(
                        value: _isOrganDonor,
                        onChanged: (v) => setState(() => _isOrganDonor = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FormSection(
                  title: context.l10n.profileSurgicalHistoryImplants,
                  icon: Icons.healing_rounded,
                  child: Column(
                    children: [
                      TagListField(
                        label: context.l10n.profilePastMajorSurgeries,
                        hint: context.l10n.profileSurgeriesHint,
                        values: _pastSurgeries,
                        onChanged: (v) => setState(() => _pastSurgeries = v),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      TagListField(
                        label: context.l10n.profileMedicalImplantsDevices,
                        hint: context.l10n.profileImplantsHint,
                        values: _implants,
                        onChanged: (v) => setState(() => _implants = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FormSection(
                  title: context.l10n.profilePrimaryPhysician,
                  icon: Icons.local_hospital_rounded,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _doctorName,
                        decoration: InputDecoration(
                          labelText: context.l10n.profileDoctorClinicName,
                          prefixIcon: const Icon(Icons.person_pin_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _doctorPhone,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: context.l10n.profileDoctorContactNumber,
                          prefixIcon: const Icon(Icons.phone_outlined),
                          hintText: '+919876543210',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: isSaving ? null : _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(context.l10n.profileSaveAllChanges),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
