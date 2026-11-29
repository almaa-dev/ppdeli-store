/// The real Android Lock Task state of the application.
enum AppPinningMode {
  /// The app is not pinned (ActivityManager.LOCK_TASK_MODE_NONE).
  none,

  /// Ordinary Android Screen Pinning (ActivityManager.LOCK_TASK_MODE_PINNED).
  pinned,

  /// Fully managed Lock Task / Kiosk mode (ActivityManager.LOCK_TASK_MODE_LOCKED).
  locked,

  /// The state could not be determined (channel error / unsupported API level).
  unknown,
}

/// Snapshot of the *actual* Android pinning state, never the saved preference.
class AppPinningStatus {
  final bool supported;
  final AppPinningMode mode;
  final int lockTaskModeState;
  final String? error;

  const AppPinningStatus({
    required this.supported,
    required this.mode,
    required this.lockTaskModeState,
    this.error,
  });

  const AppPinningStatus.unsupported({this.error})
    : supported = false,
      mode = AppPinningMode.unknown,
      lockTaskModeState = 0;

  bool get isPinned => mode == AppPinningMode.pinned;

  bool get isLocked => mode == AppPinningMode.locked;

  /// True when the app is currently held by Android in a pinning / lock task session.
  bool get isActive => isPinned || isLocked;

  factory AppPinningStatus.fromMap(Map<dynamic, dynamic> map) {
    final String rawMode = (map['mode'] ?? 'unknown').toString();
    final AppPinningMode mode = AppPinningMode.values.firstWhere(
      (AppPinningMode value) => value.name == rawMode,
      orElse: () => AppPinningMode.unknown,
    );
    return AppPinningStatus(
      supported: map['supported'] == true,
      mode: mode,
      lockTaskModeState:
          int.tryParse((map['lockTaskModeState'] ?? 0).toString()) ?? 0,
      error: map['error']?.toString(),
    );
  }
}
