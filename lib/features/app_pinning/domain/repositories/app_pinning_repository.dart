import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ppdelistore/features/app_pinning/domain/models/app_pinning_status.dart';
import 'package:ppdelistore/features/app_pinning/domain/repositories/app_pinning_repository_interface.dart';
import 'package:ppdelistore/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Talks to the Android side through a [MethodChannel] and keeps the manager
/// preference inside the existing [SharedPreferences] storage of the project.
class AppPinningRepository implements AppPinningRepositoryInterface {
  static const String channelName = 'com.ppdeli.deliverystore/app_pinning';

  final SharedPreferences sharedPreferences;

  AppPinningRepository({required this.sharedPreferences});

  static const MethodChannel _channel = MethodChannel(channelName);

  @override
  Future<bool> isEnabled() async {
    return sharedPreferences.getBool(AppConstants.appPinningEnabled) ?? false;
  }

  @override
  Future<void> setEnabled(bool value) async {
    await sharedPreferences.setBool(AppConstants.appPinningEnabled, value);
  }

  @override
  Future<String?> getLastKnownStatus() async {
    return sharedPreferences.getString(AppConstants.lastKnownPinningStatus);
  }

  @override
  Future<void> setLastKnownStatus(String status) async {
    await sharedPreferences.setString(
      AppConstants.lastKnownPinningStatus,
      status,
    );
  }

  @override
  Future<AppPinningStatus> getStatus() async {
    try {
      final Map<dynamic, dynamic>? result = await _channel.invokeMethod(
        'getStatus',
      );
      if (result == null) {
        return const AppPinningStatus.unsupported();
      }
      return AppPinningStatus.fromMap(result);
    } on PlatformException catch (error) {
      debugPrint('AppPinning: getStatus failed -> ${error.message}');
      return AppPinningStatus.unsupported(error: error.code);
    } on MissingPluginException catch (error) {
      debugPrint('AppPinning: native channel not available -> $error');
      return const AppPinningStatus.unsupported(error: 'missing_plugin');
    }
  }

  @override
  Future<AppPinningStatus> requestPinning() async {
    try {
      final Map<dynamic, dynamic>? result = await _channel.invokeMethod(
        'startPinning',
      );
      if (result == null) {
        return const AppPinningStatus.unsupported();
      }
      final AppPinningStatus status =
          AppPinningStatus.fromMap(result['status'] ?? <dynamic, dynamic>{});
      final String? error = result['error']?.toString();
      return AppPinningStatus(
        supported: status.supported,
        mode: status.mode,
        lockTaskModeState: status.lockTaskModeState,
        error: error,
      );
    } on PlatformException catch (error) {
      debugPrint('AppPinning: startPinning failed -> ${error.message}');
      return AppPinningStatus.unsupported(error: error.code);
    } on MissingPluginException catch (error) {
      debugPrint('AppPinning: native channel not available -> $error');
      return const AppPinningStatus.unsupported(error: 'missing_plugin');
    }
  }

  @override
  Future<AppPinningStatus> stopPinning() async {
    try {
      final Map<dynamic, dynamic>? result = await _channel.invokeMethod(
        'stopPinning',
      );
      if (result == null) {
        return const AppPinningStatus.unsupported();
      }
      final AppPinningStatus status =
          AppPinningStatus.fromMap(result['status'] ?? <dynamic, dynamic>{});
      final String? error = result['error']?.toString();
      return AppPinningStatus(
        supported: status.supported,
        mode: status.mode,
        lockTaskModeState: status.lockTaskModeState,
        error: error,
      );
    } on PlatformException catch (error) {
      debugPrint('AppPinning: stopPinning failed -> ${error.message}');
      return AppPinningStatus.unsupported(error: error.code);
    } on MissingPluginException catch (error) {
      debugPrint('AppPinning: native channel not available -> $error');
      return const AppPinningStatus.unsupported(error: 'missing_plugin');
    }
  }
}
