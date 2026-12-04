/// Consent purposes (§7.1 Consent.purpose).
enum ConsentPurpose {
  /// Required to use the app ("Privacy first" checkbox).
  app,

  /// Optional research sharing (screen 33 switch).
  research,
}

/// Current consent text version (§10.3).
const currentConsentVersion = '2026-12-01';

/// One row of the append-only consent history.
class ConsentRecord {
  const ConsentRecord({
    required this.purpose,
    required this.version,
    required this.granted,
    required this.at,
  });
  final ConsentPurpose purpose;
  final String version;
  final bool granted;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is ConsentRecord &&
      other.purpose == purpose &&
      other.version == version &&
      other.granted == granted &&
      other.at == at;

  @override
  int get hashCode => Object.hash(purpose, version, granted, at);
}
