/// Temporary local mode for development and UI testing.
/// Disable with --dart-define=WGER_LOCAL_MODE=false to restore server access.
const localMode = bool.fromEnvironment('WGER_LOCAL_MODE', defaultValue: true);
