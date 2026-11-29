import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';

abstract class AppPinningServiceInterface {
  Future<bool> isEnabled();

  Future<void> setEnabled(bool value);

  Future<String?> getLastKnownStatus();

  Future<void> setLastKnownStatus(String status);

  Future<AppPinningStatus> getStatus();

  Future<AppPinningStatus> requestPinning();

  Future<AppPinningStatus> stopPinning();
}
