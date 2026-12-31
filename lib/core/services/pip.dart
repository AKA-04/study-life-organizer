import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _channel = MethodChannel('studylife/pip');

/// Whether the app is shrunk to Android's floating window right now.
class Pip extends Notifier<bool> {
  @override
  bool build() {
    _channel.setMethodCallHandler((c) async {
      if (c.method == 'changed') state = c.arguments == true;
    });
    return false;
  }

  Future<bool> get supported async {
    try {
      return await _channel.invokeMethod<bool>('supported') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> enter() async {
    try {
      return await _channel.invokeMethod<bool>('enter') ?? false;
    } on Exception {
      return false;
    }
  }
}

final pipProvider = NotifierProvider<Pip, bool>(Pip.new);
final pipSupportedProvider = FutureProvider((ref) => ref.read(pipProvider.notifier).supported);
