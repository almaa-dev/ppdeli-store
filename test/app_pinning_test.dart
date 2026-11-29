// Focused tests for the App Pinning (Android Screen Pinning) feature.
//
// They cover the logic that can be verified without a device:
//  - manager only permissions (employees are rejected by the application logic),
//  - persistence of the manager preference,
//  - the mapping between the *real* Android state and the displayed status,
//  - the unpin / disable flow (including the Android system-gesture hint).

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ppdelistore/features/app_pinning/controllers/app_pinning_controller.dart';
import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';
import 'package:ppdelistore/features/app_pinning/domain/services/app_pinning_service_interface.dart';

class _FakeAppPinningService implements AppPinningServiceInterface {
  bool enabled = false;
  String? lastKnownStatus;
  AppPinningStatus status = const AppPinningStatus(
    supported: true,
    mode: AppPinningMode.none,
    lockTaskModeState: 0,
  );
  int requestPinningCalls = 0;
  int stopPinningCalls = 0;
  bool requestShouldFail = false;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
  }

  @override
  Future<String?> getLastKnownStatus() async => lastKnownStatus;

  @override
  Future<void> setLastKnownStatus(String status) async {
    lastKnownStatus = status;
  }

  @override
  Future<AppPinningStatus> getStatus() async => status;

  @override
  Future<AppPinningStatus> requestPinning() async {
    requestPinningCalls++;
    if (requestShouldFail) {
      return const AppPinningStatus(
        supported: true,
        mode: AppPinningMode.none,
        lockTaskModeState: 0,
        error: 'failed',
      );
    }
    // Android shows its own confirmation screen, the state stays NONE until
    // the user confirms the pinning.
    return status;
  }

  @override
  Future<AppPinningStatus> stopPinning() async {
    stopPinningCalls++;
    status = const AppPinningStatus(
      supported: true,
      mode: AppPinningMode.none,
      lockTaskModeState: 0,
    );
    return status;
  }
}

class _TestableAppPinningController extends AppPinningController {
  _TestableAppPinningController({
    required super.appPinningServiceInterface,
    required this.userType,
  });

  final String? userType;

  @override
  String? get currentUserType => userType;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('App Pinning - manager permissions', () {
    test('an employee cannot enable the protection', () async {
      final _FakeAppPinningService service = _FakeAppPinningService();
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'employee',
          );
      Get.put<AppPinningController>(controller);

      final bool result = await controller.enable();

      expect(result, isFalse);
      expect(service.enabled, isFalse, reason: 'preference must not be saved');
      expect(service.requestPinningCalls, 0);
    });

    test('an employee cannot disable the protection', () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..enabled = true
        ..status = const AppPinningStatus(
          supported: true,
          mode: AppPinningMode.pinned,
          lockTaskModeState: 1,
        );
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'employee',
          );
      Get.put<AppPinningController>(controller);

      final bool result = await controller.disable();

      expect(result, isFalse);
      expect(service.enabled, isTrue, reason: 'preference must stay enabled');
      expect(service.stopPinningCalls, 0);
    });

    test('the manager can enable the protection', () async {
      final _FakeAppPinningService service = _FakeAppPinningService();
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      final bool result = await controller.enable();

      expect(result, isTrue);
      expect(service.enabled, isTrue, reason: 'preference must be persisted');
      expect(service.requestPinningCalls, 1);
      expect(
        controller.statusMessageKey,
        'app_pinning_status_awaiting',
        reason: 'the app is not pinned until Android confirms it',
      );
    });
  });

  group('App Pinning - status reporting', () {
    test('reports the real pinned state, not the saved preference', () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..enabled = true
        ..status = const AppPinningStatus(
          supported: true,
          mode: AppPinningMode.pinned,
          lockTaskModeState: 1,
        );
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      await controller.initialize();

      expect(controller.statusMessageKey, 'app_pinning_status_pinned');
      expect(service.lastKnownStatus, AppPinningMode.pinned.name);
    });

    test('reports unsupported devices', () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..status = const AppPinningStatus.unsupported();
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      await controller.initialize();

      expect(controller.statusMessageKey, 'app_pinning_status_unsupported');
    });

    test('reports the disabled state when the preference is off', () async {
      final _FakeAppPinningService service = _FakeAppPinningService();
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      await controller.initialize();

      expect(controller.enabled, isFalse);
      expect(controller.statusMessageKey, 'app_pinning_status_disabled');
    });
  });

  group('App Pinning - persistence and disabling', () {
    test('the saved preference is restored on launch', () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..enabled = true;
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      await controller.initialize();

      expect(controller.enabled, isTrue);
      // Enabled but not pinned -> the native pinning flow is requested again.
      expect(service.requestPinningCalls, 1);
    });

    test('disabling stops the pinning session and clears the preference',
        () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..enabled = true
        ..status = const AppPinningStatus(
          supported: true,
          mode: AppPinningMode.pinned,
          lockTaskModeState: 1,
        );
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      final bool result = await controller.disable();

      expect(result, isTrue);
      expect(service.enabled, isFalse);
      expect(service.stopPinningCalls, 1);
      expect(controller.statusMessageKey, 'app_pinning_status_disabled');
    });

    test('a failing native request is reported as an error', () async {
      final _FakeAppPinningService service = _FakeAppPinningService()
        ..requestShouldFail = true;
      final _TestableAppPinningController controller =
          _TestableAppPinningController(
            appPinningServiceInterface: service,
            userType: 'owner',
          );
      Get.put<AppPinningController>(controller);

      final bool result = await controller.requestPinning();

      expect(result, isFalse);
      expect(controller.statusMessageKey, 'app_pinning_status_failed');
    });
  });
}
