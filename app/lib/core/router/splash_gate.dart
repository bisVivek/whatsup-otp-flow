import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the launch splash has played through.
///
/// The router keeps the app on the splash until this is true, so a fast
/// session check does not cut the animation short. It never goes back.
class SplashGate extends Notifier<bool> {
  @override
  bool build() => false;

  void finish() => state = true;
}

final splashGateProvider = NotifierProvider<SplashGate, bool>(SplashGate.new);
