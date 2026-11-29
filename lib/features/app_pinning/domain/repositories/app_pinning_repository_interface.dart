import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';

abstract class AppPinningRepositoryInterface {
  /// The manager preference (device specific). It is *not* proof that the app is pinned.
  Future<bool> isEnabled();

  Future<void> setEnabled(bool value);

  /// Last known Android state, kept for display purposes only.
  Future<String?> getLastKnownStatus();

  Future<void> setLastKnownStatus(String status);

  /// Reads the real state from Android (ActivityManager.getLockTaskModeState).
  Future<AppPinningStatus> getStatus();

  /// Requests Android Screen Pinning (Activity.startLockTask).
  Future<AppPinningStatus> requestPinning();

  /// Stops the app's own pinning session when Android allows it (Activity.stopLockTask).
  Future<AppPinningStatus> stopPinning();
}
