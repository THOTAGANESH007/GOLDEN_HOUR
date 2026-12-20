import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../profile/domain/profile_provider.dart';
import '../data/insurance_models.dart';
import '../../../core/localization/l10n.dart';

class Step5Insurance extends StatefulWidget {
  final InsuranceInfo? initialInsurance;
  final ValueChanged<InsuranceInfo?> onChanged;

  const Step5Insurance({
    super.key,
    required this.initialInsurance,
    required this.onChanged,
  });

  @override
  State<Step5Insurance> createState() => _Step5InsuranceState();
}

class _Step5InsuranceState extends State<Step5Insurance> {
  late final TextEditingController _providerCtrl;
  late final TextEditingController _policyCtrl;
  late final TextEditingController _groupCtrl;
  late final TextEditingController _validCtrl;
  late final TextEditingController _holderCtrl;

  @override
  void initState() {
    super.initState();
    final ins = widget.initialInsurance;
    _providerCtrl = TextEditingController(text: ins?.providerName ?? '');
    _policyCtrl = TextEditingController(text: ins?.policyNumber ?? '');
    _groupCtrl = TextEditingController(text: ins?.groupNumber ?? '');
    _validCtrl = TextEditingController(text: ins?.validUntil ?? '');
    _holderCtrl = TextEditingController(text: ins?.holderName ?? '');
  }

  @override
  void dispose() {
    _providerCtrl.dispose();
    _policyCtrl.dispose();
    _groupCtrl.dispose();
    _validCtrl.dispose();
    _holderCtrl.dispose();
    super.dispose();
  }

  void _emitChange() {
    final provider = _providerCtrl.text.trim();
    final policy = _policyCtrl.text.trim();
    if (provider.isEmpty && policy.isEmpty) {
      widget.onChanged(null);
      return;
    }
    widget.onChanged(
      InsuranceInfo(
        providerName: provider,
        policyNumber: policy,
        groupNumber:
            _groupCtrl.text.trim().isNotEmpty ? _groupCtrl.text.trim() : null,
        validUntil:
            _validCtrl.text.trim().isNotEmpty ? _validCtrl.text.trim() : null,
        holderName:
            _holderCtrl.text.trim().isNotEmpty ? _holderCtrl.text.trim() : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.infoLight,
                child: Icon(Icons.health_and_safety_rounded,
                    color: AppColors.info),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.insuranceHealthInsuranceOptional,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    Text(
                      context.l10n
                          .insuranceHelpsHospitalsInitiateCashlessEmergency,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _providerCtrl,
            onChanged: (_) => _emitChange(),
            decoration: InputDecoration(
              labelText: context.l10n.insuranceInsuranceProvider,
              hintText: context.l10n.insuranceEGStarHealthInsurance,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _policyCtrl,
            onChanged: (_) => _emitChange(),
            decoration: InputDecoration(
              labelText: context.l10n.insurancePolicyNumber,
              hintText: context.l10n.insuranceEGSh88429910,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _groupCtrl,
            onChanged: (_) => _emitChange(),
            decoration: InputDecoration(
              labelText: context.l10n.insuranceGroupNumberOptional,
              hintText: context.l10n.insuranceEGCorp42,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _validCtrl,
            onChanged: (_) => _emitChange(),
            decoration: InputDecoration(
              labelText: context.l10n.insuranceValidUntilOptional,
              hintText: context.l10n.insuranceYyyyMmDdOrMm,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _holderCtrl,
            onChanged: (_) => _emitChange(),
            decoration: InputDecoration(
              labelText: context.l10n.insurancePolicyHolderNameOptional,
            ),
          ),
        ],
      ),
    );
  }
}

class InsuranceFormScreen extends ConsumerStatefulWidget {
  const InsuranceFormScreen({super.key});

  @override
  ConsumerState<InsuranceFormScreen> createState() =>
      _InsuranceFormScreenState();
}

class _InsuranceFormScreenState extends ConsumerState<InsuranceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _providerCtrl;
  late final TextEditingController _policyCtrl;
  late final TextEditingController _groupCtrl;
  late final TextEditingController _validCtrl;
  late final TextEditingController _holderCtrl;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _providerCtrl = TextEditingController();
    _policyCtrl = TextEditingController();
    _groupCtrl = TextEditingController();
    _validCtrl = TextEditingController();
    _holderCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _providerCtrl.dispose();
    _policyCtrl.dispose();
    _groupCtrl.dispose();
    _validCtrl.dispose();
    _holderCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final insurance = InsuranceInfo(
      providerName: _providerCtrl.text.trim(),
      policyNumber: _policyCtrl.text.trim(),
      groupNumber:
          _groupCtrl.text.trim().isNotEmpty ? _groupCtrl.text.trim() : null,
      validUntil:
          _validCtrl.text.trim().isNotEmpty ? _validCtrl.text.trim() : null,
      holderName:
          _holderCtrl.text.trim().isNotEmpty ? _holderCtrl.text.trim() : null,
    );

    final ok = await ref
        .read(profileNotifierProvider.notifier)
        .updateProfile({'insurance_info': insurance.toJson()});

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.insuranceInsuranceDetailsSaved),
          backgroundColor: AppColors.success,
        ),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileNotifierProvider);
    final ins = profileState.profile?.insuranceInfo;
    if (!_initialized && ins != null) {
      _providerCtrl.text = ins.providerName;
      _policyCtrl.text = ins.policyNumber;
      _groupCtrl.text = ins.groupNumber ?? '';
      _validCtrl.text = ins.validUntil ?? '';
      _holderCtrl.text = ins.holderName ?? '';
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.insuranceHealthInsurance)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('insurance_provider_field'),
                  controller: _providerCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.insuranceInsuranceProvider2,
                    hintText: context.l10n.insuranceEGStarHealthInsurance,
                    prefixIcon: const Icon(Icons.business_outlined),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? context.l10n.insuranceProviderRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('insurance_policy_field'),
                  controller: _policyCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.insurancePolicyNumber2,
                    hintText: context.l10n.insuranceEGSh88429910,
                    prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? context.l10n.insurancePolicyRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('insurance_group_field'),
                  controller: _groupCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.insuranceGroupNumberOptional,
                    prefixIcon: const Icon(Icons.group_work_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('insurance_valid_field'),
                  controller: _validCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.insuranceValidUntilOptional,
                    hintText: context.l10n.insuranceYyyyMmDdOrMm,
                    prefixIcon: const Icon(Icons.event_available_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('insurance_holder_field'),
                  controller: _holderCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.insurancePolicyHolderNameOptional,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('save_insurance_button'),
                  onPressed: profileState.isSaving ? null : _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(
                    profileState.isSaving
                        ? context.l10n.insuranceSaving
                        : context.l10n.insuranceSaveInsurance,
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
