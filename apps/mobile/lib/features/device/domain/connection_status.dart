/// Phone ⇄ wearable connection states (CLAUDE.md §6.4):
///
/// `notPaired → scanning → pairing → linked → connecting → connected ⇄ syncing
///  → outOfRange → reconnecting → connected`
enum ConnectionStatus {
  /// No bond stored: show "Meet your ONDA+" (6).
  notPaired,

  /// Looking for the wearable (scan, ≤ 10 s).
  scanning,

  /// PAIR_REQUEST sent, waiting for PAIR_OK.
  pairing,

  /// Bond stored, no open link yet.
  linked,

  /// Link open, HELLO handshake in progress.
  connecting,

  /// HELLO_OK received; live events flow.
  connected,

  /// REQ_SINCE catch-up batch in progress.
  syncing,

  /// Wearable closed with 4000 or 30 s without PONG: "Works on its own" (13).
  outOfRange,

  /// Link lost for another reason (or wearable back in range, handshaking).
  reconnecting;

  bool get isLinkUp => this == connected || this == syncing;
  bool get isPaired => this != notPaired && this != scanning && this != pairing;
}
