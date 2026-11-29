import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:ppdelistore/common/widgets/confirmation_dialog_widget.dart';
import 'package:ppdelistore/common/widgets/custom_snackbar_widget.dart';
import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';
import 'package:ppdelistore/features/app_pinning/domain/services/app_pinning_service_interface.dart';
import 'package:ppdelistore/features/auth/controllers/auth_controller.dart';
import 'package:ppdelistore/util/images.dart';

/// Controls the Android "App Pinning" (Screen Pinning) protection.
///
/// The manager preference and the real Android state are two different values:
///  - [_enabled]  -> the persisted manager preference (device specific).
///  - [_status]   -> the *actual* state reported by
///                    ActivityManager.getLockTaskModeState().
class AppPinningController extends GetxController with WidgetsBindingObserver {
  AppPinningController({required this.appPinningServiceInterface});

  final AppPinningServiceInterface appPinningServiceInterface;

  /// Minimum delay between two automatic pinning requests, so Android is never
  /// flooded with repeated system confirmation screens.
  static const Duration _autoRequestCooldown = Duration(seconds: 30);

  /// Minimum delay between two "pin again?" offers.
  static const Duration _offerCooldown = Duration(seconds: 60);

  bool _enabled = false;
  bool get enabled => _enabled;

  AppPinningStatus _status = const AppPinningStatus.unsupported();
  AppPinningStatus get status => _status;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool _isInitialized = false;
  bool _isAwaitingConfirmation = false;
  bool _wasUnpinnedByUser = false;
  bool _requestInFlight = false;
  DateTime? _lastAutoRequestAt;
  DateTime? _lastOfferAt;

  /// The logged in user type ('owner' = shop manager, 'employee' = employee).
  String? get currentUserType {
    try {
      return Get.find<AuthController>().getUserType();
    } catch (_) {
      return null;
    }
  }

  /// Only the shop owner / administrator may change this setting.
  bool get isManager => currentUserType == 'owner';

  /// Translation key describing the *current* real state.
  String get statusMessageKey {
    if (!_status.supported) {
      return 'app_pinning_status_unsupported';
    }
    if (_status.error != null) {
      return 'app_pinning_status_failed';
    }
    if (_status.isActive) {
      return 'app_pinning_status_pinned';
    }
    if (!_enabled) {
      return 'app_pinning_status_disabled';
    }
    if (_wasUnpinnedByUser) {
      return 'app_pinning_status_cancelled';
    }
    return 'app_pinning_status_awaiting';
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    // The native channel is only reachable once the engine is attached to the
    // activity, therefore the first interaction is delayed to the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => initialize());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleResume();
    }
  }

  /// Reads the saved preference, the real Android state and (when needed)
  /// requests the native pinning flow.
  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }
    _isInitialized = true;
    _enabled = await appPinningServiceInterface.isEnabled();
    await refreshStatus(notify: false);
    if (_enabled && !_status.isActive) {
      // The manager enabled the protection on this device, so the protection
      // stays active for every user of the device (an employee cannot switch it
      // off, but is also protected by it).
      await requestPinning(auto: true);
    }
    update();
  }

  Future<void> _handleResume() async {
    if (!_isInitialized) {
      return;
    }
    final bool wasActive = _status.isActive;
    final bool wasAwaitingConfirmation = _isAwaitingConfirmation;
    await refreshStatus(notify: false);
    if (_status.isActive) {
      _isAwaitingConfirmation = false;
      _wasUnpinnedByUser = false;
    } else if (_enabled) {
      // The user unpinned the app (or declined the system confirmation).
      _wasUnpinnedByUser = wasActive || wasAwaitingConfirmation;
      _isAwaitingConfirmation = false;
      await _offerToPinAgain();
    }
    update();
  }

  /// Reads the actual Android state and stores it for display purposes.
  Future<void> refreshStatus({bool notify = true}) async {
    _status = await appPinningServiceInterface.getStatus();
    debugPrint(
      'AppPinning: real android state -> ${_status.mode.name} '
      '(lockTaskModeState=${_status.lockTaskModeState}, '
      'supported=${_status.supported}, enabled=$_enabled)',
    );
    await appPinningServiceInterface.setLastKnownStatus(_status.mode.name);
    if (notify) {
      update();
    }
  }

  Future<bool> toggle() async {
    return _enabled ? disable() : enable();
  }

  /// Shows a feedback message. It is skipped when there is no UI context
  /// (for example while the app is starting up or in a headless test).
  void _showFeedback(String messageKey, {bool isError = true}) {
    if (Get.context == null) {
      return;
    }
    showCustomSnackBar(messageKey.tr, isError: isError);
  }

  /// Enables the protection (manager only).
  Future<bool> enable() async {
    if (!isManager) {
      _showFeedback('you_have_no_permission_to_access_this_feature');
      return false;
    }
    if (_isBusy) {
      return false;
    }
    _isBusy = true;
    update();
    try {
      await refreshStatus(notify: false);
      if (!_status.supported) {
        _showFeedback('app_pinning_status_unsupported');
        return false;
      }
      _enabled = true;
      _wasUnpinnedByUser = false;
      await appPinningServiceInterface.setEnabled(true);
      await requestPinning(auto: false);
      return true;
    } finally {
      _isBusy = false;
      update();
    }
  }

  /// Disables the protection (manager only).
  Future<bool> disable() async {
    if (!isManager) {
      _showFeedback('you_have_no_permission_to_access_this_feature');
      return false;
    }
    if (_isBusy) {
      return false;
    }
    _isBusy = true;
    update();
    try {
      _enabled = false;
      _isAwaitingConfirmation = false;
      _wasUnpinnedByUser = false;
      await appPinningServiceInterface.setEnabled(false);
      // Always work with the real Android state, not with a cached value.
      await refreshStatus(notify: false);
      if (_status.isActive) {
        await appPinningServiceInterface.stopPinning();
        await refreshStatus(notify: false);
        if (_status.isActive) {
          // Ordinary Screen Pinning can only be left through the system gesture.
          _showFeedback('app_pinning_stop_manual_required');
        }
      }
      return true;
    } finally {
      _isBusy = false;
      update();
    }
  }

  /// Requests the Android Screen Pinning flow.
  /// [auto] requests are throttled and are only used on launch / resume.
  Future<bool> requestPinning({bool auto = false}) async {
    if (_requestInFlight) {
      return false;
    }
    final DateTime now = DateTime.now();
    if (auto) {
      if (_lastAutoRequestAt != null &&
          now.difference(_lastAutoRequestAt!) < _autoRequestCooldown) {
        return false;
      }
      _lastAutoRequestAt = now;
    }
    _requestInFlight = true;
    try {
      final AppPinningStatus result = await appPinningServiceInterface
          .requestPinning();
      debugPrint(
        'AppPinning: startPinning(auto=$auto) -> mode=${result.mode.name}, '
        'error=${result.error}, state=${result.lockTaskModeState}',
      );
      _status = result;
      if (result.error != null) {
        _showFeedback('app_pinning_status_failed');
      } else {
        _isAwaitingConfirmation = !result.isActive;
      }
      await appPinningServiceInterface.setLastKnownStatus(result.mode.name);
      update();
      return result.error == null;
    } catch (_) {
      _status = const AppPinningStatus.unsupported(error: 'channel_error');
      _showFeedback('app_pinning_status_failed');
      update();
      return false;
    } finally {
      _requestInFlight = false;
    }
  }

  /// Offers to pin the app again after the user removed the pinning.
  Future<void> _offerToPinAgain() async {
    if (Get.context == null) {
      return;
    }
    if (Get.isDialogOpen == true) {
      return;
    }
    final DateTime now = DateTime.now();
    if (_lastOfferAt != null &&
        now.difference(_lastOfferAt!) < _offerCooldown) {
      return;
    }
    _lastOfferAt = now;
    debugPrint('AppPinning: offering to pin the app again');
    Get.dialog(
      ConfirmationDialogWidget(
        icon: Images.warning,
        title: 'app_pinning_status_cancelled'.tr,
        description: 'app_pinning_repin_offer'.tr,
        onYesButtonText: 'yes'.tr,
        onNoButtonText: 'no'.tr,
        onYesPressed: () {
          Get.back();
          requestPinning(auto: false);
        },
      ),
    );
  }
}
