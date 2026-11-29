import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';
import 'package:ppdelistore/features/app_pinning/domain/repositories/app_pinning_repository_interface.dart';
import 'package:ppdelistore/features/app_pinning/domain/services/app_pinning_service_interface.dart';

class AppPinningService implements AppPinningServiceInterface {
  final AppPinningRepositoryInterface appPinningRepositoryInterface;

  AppPinningService({required this.appPinningRepositoryInterface});

  @override
  Future<bool> isEnabled() {
    return appPinningRepositoryInterface.isEnabled();
  }

  @override
  Future<void> setEnabled(bool value) {
    return appPinningRepositoryInterface.setEnabled(value);
  }

  @override
  Future<String?> getLastKnownStatus() {
    return appPinningRepositoryInterface.getLastKnownStatus();
  }

  @override
  Future<void> setLastKnownStatus(String status) {
    return appPinningRepositoryInterface.setLastKnownStatus(status);
  }

  @override
  Future<AppPinningStatus> getStatus() {
    return appPinningRepositoryInterface.getStatus();
  }

  @override
  Future<AppPinningStatus> requestPinning() {
    return appPinningRepositoryInterface.requestPinning();
  }

  @override
  Future<AppPinningStatus> stopPinning() {
    return appPinningRepositoryInterface.stopPinning();
  }
}
