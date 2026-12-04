import '../../../data/api/api_client.dart';
import '../../../data/secure/secure_store.dart';
import '../domain/invite.dart';

/// Invite redeem and the start-route decision (§10.2, §6.11).
class OnboardingRepository {
  OnboardingRepository({required this._api, required this._secure});

  final ApiClient _api;
  final SecureStore _secure;

  /// Redeems [code] ("ABCD-1234", any case) and stores token + ids.
  /// Throws [InviteException] with a typed [InviteFailure].
  Future<Account> redeem(String code) async {
    final formatted = formatInviteCode(code);
    try {
      final r = await _api.redeemInvite(formatted);
      await _secure.saveAccount(
        accessToken: r.accessToken,
        participantId: r.participantId,
        pseudoId: r.pseudoId,
      );
      return Account(participantId: r.participantId, pseudoId: r.pseudoId);
    } on ApiException catch (e) {
      throw InviteException(_failureFor(e));
    }
  }

  static InviteFailure _failureFor(ApiException e) {
    if (e.isNetwork) return InviteFailure.network;
    if (e.statusCode == 404) return InviteFailure.notFound;
    if (e.statusCode == 410) {
      return switch (e.reason) {
        'expired' => InviteFailure.expired,
        'used' => InviteFailure.used,
        'revoked' => InviteFailure.revoked,
        _ => InviteFailure.unknown,
      };
    }
    return InviteFailure.unknown;
  }

  /// `/welcome` if no token, `/pair` if token but no bond, else `/home`.
  Future<String> startRoute() async {
    final token = await _secure.accessToken;
    if (token == null || token.isEmpty) return StartRoute.welcome;
    if (await _secure.bond == null) return StartRoute.pair;
    return StartRoute.home;
  }

  Future<String?> get pseudoId => _secure.pseudoId;
  Future<bool> get hasAccount async => (await _secure.accessToken) != null;
}
