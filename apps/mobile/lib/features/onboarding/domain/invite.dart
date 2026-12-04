/// Why an invite code was refused (§7.2: 404 / 410 {reason}).
enum InviteFailure {
  /// "We couldn't find that code."
  notFound,

  /// "That code has expired. Ask for a new invite."
  expired,

  /// "That code has already been used."
  used,

  /// Revoked by an admin (shown like notFound in the demo copy).
  revoked,

  /// Backend unreachable.
  network,

  /// Anything else.
  unknown;

  /// Copy from §10.2.
  String get message => switch (this) {
    notFound || revoked => "We couldn't find that code.",
    expired => 'That code has expired. Ask for a new invite.',
    used => 'That code has already been used.',
    network =>
      "Can't reach the ONDA+ server. Check your connection and try again.",
    unknown => 'Something went wrong. Please try again.',
  };
}

class InviteException implements Exception {
  const InviteException(this.failure);
  final InviteFailure failure;
  String get message => failure.message;
  @override
  String toString() => 'InviteException(${failure.name})';
}

/// Result of a successful redeem.
class Account {
  const Account({required this.participantId, required this.pseudoId});
  final String participantId;

  /// e.g. "P-7F3A9C" — shown everywhere instead of identity.
  final String pseudoId;
}

/// Upper-cases, strips anything but A–Z/0–9 and inserts the dash:
/// "abcd1234" → "ABCD-1234". Max 8 characters (+ dash).
String formatInviteCode(String raw) {
  final clean = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  final cut = clean.length > 8 ? clean.substring(0, 8) : clean;
  return cut.length > 4 ? '${cut.substring(0, 4)}-${cut.substring(4)}' : cut;
}

/// Continue is enabled once 8 characters are typed (§10.2).
bool isCompleteInviteCode(String formatted) =>
    formatted.replaceAll('-', '').length == 8;

/// Start routes (§6.11).
abstract final class StartRoute {
  static const welcome = '/welcome';
  static const pair = '/pair';
  static const home = '/home';
}
