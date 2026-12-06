class InsuranceInfo {
  final String providerName;
  final String policyNumber;
  final String? groupNumber;
  final String? validUntil;
  final String? holderName;

  const InsuranceInfo({
    required this.providerName,
    required this.policyNumber,
    this.groupNumber,
    this.validUntil,
    this.holderName,
  });

  factory InsuranceInfo.fromJson(Map<String, dynamic> json) {
    return InsuranceInfo(
      providerName: json['provider_name'] as String? ?? '',
      policyNumber: json['policy_number'] as String? ?? '',
      groupNumber: json['group_number'] as String?,
      validUntil: json['valid_until'] as String?,
      holderName: json['holder_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'provider_name': providerName,
      'policy_number': policyNumber,
      if (groupNumber != null && groupNumber!.isNotEmpty)
        'group_number': groupNumber,
      if (validUntil != null && validUntil!.isNotEmpty)
        'valid_until': validUntil,
      if (holderName != null && holderName!.isNotEmpty)
        'holder_name': holderName,
    };
  }

  InsuranceInfo copyWith({
    String? providerName,
    String? policyNumber,
    String? groupNumber,
    String? validUntil,
    String? holderName,
  }) {
    return InsuranceInfo(
      providerName: providerName ?? this.providerName,
      policyNumber: policyNumber ?? this.policyNumber,
      groupNumber: groupNumber ?? this.groupNumber,
      validUntil: validUntil ?? this.validUntil,
      holderName: holderName ?? this.holderName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InsuranceInfo &&
          runtimeType == other.runtimeType &&
          providerName == other.providerName &&
          policyNumber == other.policyNumber &&
          groupNumber == other.groupNumber &&
          validUntil == other.validUntil &&
          holderName == other.holderName;

  @override
  int get hashCode =>
      providerName.hashCode ^
      policyNumber.hashCode ^
      groupNumber.hashCode ^
      validUntil.hashCode ^
      holderName.hashCode;
}
