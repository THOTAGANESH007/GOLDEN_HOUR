import '../../../../core/localization/l10n.dart';

/// Gender values as stored on the backend, in display order.
const List<String> genderOptions = [
  'Male',
  'Female',
  'Non-binary',
  'Prefer not to say',
];

/// Translated label for a stored gender value (unknown values shown as is).
String genderLabel(AppLocalizations l, String gender) => switch (gender) {
      'Male' => l.genderMale,
      'Female' => l.genderFemale,
      'Non-binary' => l.genderNonBinary,
      'Prefer not to say' => l.genderPreferNotToSay,
      _ => gender,
    };

/// Translated name of a profile field the backend reports as missing
/// (see `_completion_score` in backend/app/api/v1/profile.py).
String missingFieldLabel(AppLocalizations l, String field) => switch (field) {
      'blood_group' => l.bloodGroup,
      'full_name' => l.profileFullLegalName,
      'age' => l.missingFieldAge,
      'gender' => l.profileGender,
      'allergies' => l.homeAllergies,
      'chronic_conditions' => l.homeConditions,
      'medications' => l.homeMedications,
      'emergency_contacts' => l.homeContacts,
      'insurance' => l.insuranceHealthInsurance,
      'doctor_phone' => l.profileDoctorContactNumber,
      _ => field.replaceAll('_', ' '),
    };
