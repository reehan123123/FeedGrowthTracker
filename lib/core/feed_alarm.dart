import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';

/// Rings a bundled alarm when a running feed reaches its target. It never
/// stops or alters the feed; the parent decides when to stop.
class FeedAlarm extends ChangeNotifier {
  static const _asset = 'audio/alarm.mp3';

  AudioPlayer? _player;
  bool ringing = false;
  bool _primed = false;
  int _firedForTargetSeconds = -1;

  AudioPlayer get _audio => _player ??= AudioPlayer();

  /// Browsers only allow audio after a user gesture, so this is called from the
  /// Start feed tap to unlock playback (silently) for later.
  Future<void> prime() async {
    if (_primed) return;
    _primed = true;
    try {
      await _audio.setVolume(0);
      await _audio.play(AssetSource(_asset));
      await _audio.stop();
      await _audio.setVolume(1);
    } catch (_) {
      _primed = false;
    }
  }

  void check(AppController c, DateTime now) {
    final started = c.activeStartedAt;
    if (started == null) {
      if (ringing) silence();
      _firedForTargetSeconds = -1;
      return;
    }
    final target = c.timer.target(c.activeExtensions);
    final reached = c.timer.elapsed(started, now) >= target;
    if (!reached) {
      if (ringing) silence();
      return;
    }
    if (!ringing && _firedForTargetSeconds != target.inSeconds) {
      _firedForTargetSeconds = target.inSeconds;
      _start();
    }
  }

  Future<void> _start() async {
    ringing = true;
    notifyListeners();
    HapticFeedback.heavyImpact();
    try {
      await _audio.setReleaseMode(ReleaseMode.loop);
      await _audio.setVolume(1);
      await _audio.play(AssetSource(_asset));
    } catch (_) {
      // Sound can be blocked by the browser; the on-screen alert still shows.
    }
  }

  Future<void> silence() async {
    if (!ringing) return;
    ringing = false;
    notifyListeners();
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }
}
