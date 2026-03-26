import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DeviceInfoSnapshot {
  DeviceInfoSnapshot({
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.appVersion,
    required this.packageVersion,
  });

  final String platform;
  final String osVersion;
  final String deviceModel;
  final String appVersion;
  final String packageVersion;

  Map<String, dynamic> toJson() {
    return {
      'platform': platform,
      'osVersion': osVersion,
      'deviceModel': deviceModel,
      'appVersion': appVersion,
      'packageVersion': packageVersion,
    };
  }
}

class DeviceInfoService {
  final DeviceInfoPlugin _plugin = DeviceInfoPlugin();

  Future<DeviceInfoSnapshot> capture() async {
    final packageInfo = await PackageInfo.fromPlatform();

    if (Platform.isAndroid) {
      final info = await _plugin.androidInfo;
      return DeviceInfoSnapshot(
        platform: 'android',
        osVersion: info.version.release,
        deviceModel: '${info.manufacturer} ${info.model}',
        appVersion: packageInfo.version,
        packageVersion: packageInfo.buildNumber,
      );
    }

    if (Platform.isIOS) {
      final info = await _plugin.iosInfo;
      return DeviceInfoSnapshot(
        platform: 'ios',
        osVersion: info.systemVersion,
        deviceModel: info.utsname.machine,
        appVersion: packageInfo.version,
        packageVersion: packageInfo.buildNumber,
      );
    }

    if (Platform.isWindows) {
      final info = await _plugin.windowsInfo;
      return DeviceInfoSnapshot(
        platform: 'windows',
        osVersion: info.displayVersion,
        deviceModel: info.productName,
        appVersion: packageInfo.version,
        packageVersion: packageInfo.buildNumber,
      );
    }

    if (Platform.isMacOS) {
      final info = await _plugin.macOsInfo;
      return DeviceInfoSnapshot(
        platform: 'macos',
        osVersion: info.osRelease,
        deviceModel: info.model,
        appVersion: packageInfo.version,
        packageVersion: packageInfo.buildNumber,
      );
    }

    if (Platform.isLinux) {
      final info = await _plugin.linuxInfo;
      return DeviceInfoSnapshot(
        platform: 'linux',
        osVersion: info.version ?? 'unknown',
        deviceModel: info.prettyName,
        appVersion: packageInfo.version,
        packageVersion: packageInfo.buildNumber,
      );
    }

    return DeviceInfoSnapshot(
      platform: 'unknown',
      osVersion: 'unknown',
      deviceModel: 'unknown',
      appVersion: packageInfo.version,
      packageVersion: packageInfo.buildNumber,
    );
  }
}
