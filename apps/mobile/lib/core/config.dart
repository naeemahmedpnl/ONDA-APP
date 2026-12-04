/// App configuration read from `--dart-define` values (CLAUDE.md §3.2).
///
/// ```
/// flutter run --dart-define=API_BASE=http://localhost:3000/v1 \
///             --dart-define=WEARABLE_WS=ws://localhost:8787/link
/// ```
/// On the Android emulator replace `localhost` with `10.0.2.2`.
class Config {
  const Config({
    this.apiBase = defaultApiBase,
    this.wearableWs = defaultWearableWs,
    this.databaseName = 'onda',
  });

  /// Reads the dart-defines, falling back to the local demo defaults.
  factory Config.fromEnvironment() => const Config(
    apiBase: String.fromEnvironment('API_BASE', defaultValue: defaultApiBase),
    wearableWs: String.fromEnvironment(
      'WEARABLE_WS',
      defaultValue: defaultWearableWs,
    ),
  );

  static const defaultApiBase = 'http://localhost:3000/v1';
  static const defaultWearableWs = 'ws://localhost:8787/link';

  /// Backend base URL including the `/v1` prefix.
  final String apiBase;

  /// Virtual wearable link endpoint (stands in for Bluetooth).
  final String wearableWs;

  /// File name (without extension) of the encrypted Drift database.
  final String databaseName;
}
