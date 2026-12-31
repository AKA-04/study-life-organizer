import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _device = MethodChannel('studylife/device');
final _latest = Uri.https('api.github.com', '/repos/AKA-04/study-life-organizer/releases/latest');

/// A published version that is newer than the installed one.
class AppUpdate {
  const AppUpdate(this.version, this.apk, this.size);
  final String version;
  final Uri apk;
  final int size;
}

List<int>? _parts(String version) {
  final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+\d+)?$').firstMatch(version.trim());
  return m == null ? null : [for (var i = 1; i < 4; i++) int.parse(m[i]!)];
}

bool isNewer(String version, String installed) {
  final a = _parts(version), b = _parts(installed);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Reads GitHub's "latest release" reply. Null when it isn't newer, or has no
/// file for this device. [abis] lists the device's processor types, best first.
AppUpdate? readRelease(Object? json, {required String installed, required List<String> abis}) {
  if (json is! Map || json['assets'] is! List) return null;
  final tag = '${json['tag_name']}';
  if (!isNewer(tag, installed)) return null;
  for (final abi in abis) {
    for (final a in (json['assets'] as List).whereType<Map>()) {
      final url = Uri.tryParse('${a['browser_download_url']}');
      final size = a['size'];
      if (a['name'] == 'app-$abi-release.apk' && url != null && url.isScheme('https') && size is int && size > 0) {
        return AppUpdate(_parts(tag)!.join('.'), url, size);
      }
    }
  }
  return null;
}

class Updater {
  /// Null when up to date. Throws when GitHub can't be asked.
  Future<AppUpdate?> check() async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final installed = await _device.invokeMethod<String>('version');
      final abis = await _device.invokeListMethod<String>('abis');
      if (installed == null || abis == null) return null;
      return await () async {
        final reply = await (await http.getUrl(_latest)).close();
        if (reply.statusCode != 200) throw HttpException('${reply.statusCode}');
        return readRelease(jsonDecode(await utf8.decodeStream(reply)), installed: installed, abis: abis);
      }()
          .timeout(const Duration(seconds: 15));
    } finally {
      http.close(force: true);
    }
  }

  /// Emits the downloaded share (0 to 1). Ends once Android's installer is
  /// open, which checks the signature and asks the user. Throws on failure.
  Stream<double> install(AppUpdate update) async* {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'update'));
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'study-life-${update.version}.apk'));
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    final out = await file.open(mode: FileMode.write);
    try {
      final reply = await (await http.getUrl(update.apk)).close();
      if (reply.statusCode != 200) throw HttpException('${reply.statusCode}');
      var got = 0;
      await for (final bytes in reply.timeout(const Duration(seconds: 30))) {
        await out.writeFrom(bytes);
        got += bytes.length;
        yield (got / update.size).clamp(0, 1);
      }
      if (got != update.size) throw const HttpException('incomplete');
    } finally {
      await out.close();
      http.close(force: true);
    }
    final opened = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
    if (opened.type != ResultType.done) throw FileSystemException(opened.message, file.path);
  }
}

final updaterProvider = Provider((_) => Updater());
