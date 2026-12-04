import 'package:equatable/equatable.dart';

/// One row in the consent history (append-only, §7.2 `POST /me/consents`).
class ConsentRecord extends Equatable {
  const ConsentRecord({
    required this.purpose,
    required this.granted,
    required this.version,
    required this.at,
  });

  /// "app" | "research".
  final String purpose;
  final bool granted;

  /// e.g. "2026-12-01".
  final String version;
  final DateTime at;

  @override
  List<Object?> get props => [purpose, granted, version, at];
}
