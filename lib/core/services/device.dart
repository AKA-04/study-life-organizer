import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _channel = MethodChannel('studylife/device');

/// Huawei closes background apps unless the user allows them, which stops
/// alarms. No app may change that setting itself.
final isHuaweiProvider = FutureProvider<bool>((ref) async {
  try {
    final maker = await _channel.invokeMethod<String>('maker') ?? '';
    return maker.toLowerCase() == 'huawei';
  } on Exception {
    return false;
  }
});

/// Opens the system page of this app.
Future<bool> openAppSettings() async {
  try {
    return await _channel.invokeMethod<bool>('settings') ?? false;
  } on Exception {
    return false;
  }
}
