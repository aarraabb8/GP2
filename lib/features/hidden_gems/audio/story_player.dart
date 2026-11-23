import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks text aloud. Replaceable in tests.
abstract interface class StoryVoice {
  /// Speaks [text] in [languageCode] ('en-US' / 'ar') and completes when the
  /// voice finishes or is stopped.
  Future<void> speak(String text, {required String languageCode, required double rate});
  Future<void> stop();

  /// Whether a voice for [languageCode] is installed (null = unknown).
  Future<bool?> hasLanguage(String languageCode);
}

/// Device text-to-speech (`flutter_tts`). No recorded audio files exist yet,
/// so stories are narrated by the device voice from the transcript.
class DeviceStoryVoice implements StoryVoice {
  DeviceStoryVoice() {
    _tts.setCompletionHandler(_finish);
    _tts.setCancelHandler(_finish);
    // A browser reports our own stop() as an "interrupted" error; anything
    // else (no voice for the language, synthesis failed) is a real failure
    // and must not look like a finished chapter.
    _tts.setErrorHandler((msg) => _stopping ? _finish() : _fail('$msg'));
  }

  final FlutterTts _tts = FlutterTts();
  Completer<void>? _done;
  bool _stopping = false;

  void _fail(String message) {
    final d = _done;
    _done = null;
    if (d != null && !d.isCompleted) d.completeError(StateError('tts_failed: $message'));
  }

  void _finish() {
    final d = _done;
    _done = null;
    if (d != null && !d.isCompleted) d.complete();
  }

  @override
  Future<void> speak(String text, {required String languageCode, required double rate}) async {
    _finish();
    // Browsers without a voice for the language often "finish" instantly
    // and silently. Check first, and treat an impossibly fast finish as a
    // failure so the player says so instead of skipping chapters.
    if (await hasLanguage(languageCode) == false) {
      throw StateError('tts_failed: no voice for $languageCode');
    }
    final done = _done = Completer<void>();
    await _tts.setLanguage(languageCode);
    await _tts.setSpeechRate(rate);
    final watch = Stopwatch()..start();
    await _tts.speak(text);
    await done.future;
    final minimum = Duration(milliseconds: (text.length * 20).clamp(800, 8000));
    if (!_stopping && watch.elapsed < minimum) {
      throw StateError('tts_failed: finished too fast');
    }
  }

  @override
  Future<void> stop() async {
    _stopping = true;
    try {
      await _tts.stop();
    } finally {
      _finish();
      _stopping = false;
    }
  }

  @override
  Future<bool?> hasLanguage(String languageCode) async {
    try {
      final r = await _tts.isLanguageAvailable(languageCode);
      return r is bool ? r : null;
    } on Object {
      return null;
    }
  }
}

enum PlayerState { idle, playing, paused, finished, unavailable }

/// Plays a story chapter by chapter. Pausing stops the voice and resumes
/// from the start of the current chapter (TTS cannot resume mid-sentence).
class StoryPlayer extends ChangeNotifier {
  StoryPlayer({required this.chapters, required this.languageCode, StoryVoice? voice})
      : _voice = voice ?? DeviceStoryVoice();

  /// Text of each chapter.
  final List<String> chapters;
  final String languageCode;
  final StoryVoice _voice;

  int _index = 0;
  PlayerState _state = PlayerState.idle;
  double rate = 0.5;
  int _token = 0;

  int get index => _index;
  PlayerState get state => _state;
  bool get isPlaying => _state == PlayerState.playing;

  /// 0..1 by chapter.
  double get progress => chapters.isEmpty ? 0 : (_state == PlayerState.finished ? 1 : _index / chapters.length);

  void _set(PlayerState s) {
    _state = s;
    notifyListeners();
  }

  Future<void> play() async {
    if (chapters.isEmpty) return;
    if (_state == PlayerState.finished) _index = 0;
    final token = ++_token;
    _set(PlayerState.playing);
    try {
      while (_index < chapters.length) {
        await _voice.speak(chapters[_index], languageCode: languageCode, rate: rate);
        if (token != _token) return; // paused, skipped or disposed
        _index++;
        notifyListeners();
      }
      _set(PlayerState.finished);
    } on Object {
      if (token == _token) _set(PlayerState.unavailable);
    }
  }

  Future<void> pause() async {
    _token++;
    await _voice.stop();
    _set(PlayerState.paused);
  }

  Future<void> toggle() => isPlaying ? pause() : play();

  Future<void> jumpTo(int i) async {
    if (chapters.isEmpty) return;
    final wasPlaying = isPlaying;
    _token++;
    await _voice.stop();
    _index = i.clamp(0, chapters.length - 1);
    _set(PlayerState.paused);
    if (wasPlaying) unawaited(play());
  }

  Future<void> next() => jumpTo(_index + 1);
  Future<void> previous() => jumpTo(_index - 1);

  @override
  void dispose() {
    _token++;
    unawaited(_voice.stop());
    super.dispose();
  }
}
