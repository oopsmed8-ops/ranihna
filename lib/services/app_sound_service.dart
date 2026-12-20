import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_service.dart';

class AmbientTrack {
  final int number;
  final String asset;

  const AmbientTrack({required this.number, required this.asset});

  String get label => 'الموسيقى $number';
}

/// Centralized audio controller: click sounds + a numbered ambient playlist.
/// Put tracks in assets/audio/music/ as 1.mp3, 2.mp3, 3.mp3 ...
class AppSoundService {
  AppSoundService._();
  static final AppSoundService instance = AppSoundService._();

  static const _trackKey = 'settings_music_track';
  final AudioPlayer _click = AudioPlayer();
  final AudioPlayer _music = AudioPlayer();
  final List<AmbientTrack> _tracks = [];
  bool _initialized = false;
  bool _musicPlaying = false;
  DateTime? _lastClickAt;
  int _currentTrack = 0;

  List<AmbientTrack> get tracks => List.unmodifiable(_tracks);
  int get currentTrack => _currentTrack;
  AmbientTrack? get current => _tracks.isEmpty ? null : _tracks[_currentTrack.clamp(0, _tracks.length - 1)];
  bool get isPlaying => _musicPlaying;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _click.setReleaseMode(ReleaseMode.stop);
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.08);
      await _music.setPlayerMode(PlayerMode.mediaPlayer);
      await _loadTracks();
      await syncMusicWithSettings();
    } catch (_) {}
  }

  Future<void> _loadTracks() async {
    _tracks.clear();
    try {
      final raw = await rootBundle.loadString('AssetManifest.json');
      final manifest = jsonDecode(raw);
      if (manifest is Map) {
        final names = manifest.keys
            .whereType<String>()
            .where((x) => x.startsWith('assets/audio/music/'))
            .where((x) => RegExp(r'^assets/audio/music/\d+\.(mp3|m4a|wav|ogg)$', caseSensitive: false).hasMatch(x))
            .toList();
        names.sort((a, b) => _trackNumber(a).compareTo(_trackNumber(b)));
        for (final asset in names) {
          _tracks.add(AmbientTrack(number: _trackNumber(asset), asset: asset));
        }
      }
    } catch (_) {}

    // Keep the existing ambient asset working until the numbered playlist is uploaded.
    if (_tracks.isEmpty) {
      _tracks.add(const AmbientTrack(number: 0, asset: 'assets/audio/ambient.wav'));
    }

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_trackKey) ?? 0;
    _currentTrack = saved.clamp(0, _tracks.length - 1);
  }

  int _trackNumber(String asset) {
    final name = asset.split('/').last.split('.').first;
    return int.tryParse(name) ?? 0;
  }

  Future<void> click() async {
    try {
      if (!await SettingsService.soundsEnabled()) return;
      final now = DateTime.now();
      if (_lastClickAt != null && now.difference(_lastClickAt!).inMilliseconds < 90) return;
      _lastClickAt = now;
      await _click.stop();
      await _click.play(AssetSource('audio/click.wav'), volume: 0.28);
    } catch (_) {}
  }

  Future<void> startMusic() async {
    try {
      if (!await SettingsService.musicEnabled() || _musicPlaying) return;
      if (_tracks.isEmpty) await _loadTracks();
      final track = current;
      if (track == null) return;
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.08);
      await _music.play(AssetSource(track.asset.replaceFirst('assets/', '')));
      _musicPlaying = true;
    } catch (_) {
      _musicPlaying = false;
    }
  }

  Future<void> stopMusic() async {
    try { await _music.stop(); } catch (_) {}
    _musicPlaying = false;
  }

  Future<void> selectTrack(int index) async {
    if (_tracks.isEmpty) return;
    _currentTrack = index.clamp(0, _tracks.length - 1);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_trackKey, _currentTrack);
    if (_musicPlaying) {
      await stopMusic();
      await startMusic();
    }
  }

  Future<void> nextTrack() async {
    if (_tracks.length < 2) return;
    await selectTrack((_currentTrack + 1) % _tracks.length);
  }

  Future<void> previousTrack() async {
    if (_tracks.length < 2) return;
    await selectTrack((_currentTrack - 1 + _tracks.length) % _tracks.length);
  }

  Future<void> syncMusicWithSettings() async {
    try {
      if (await SettingsService.musicEnabled()) {
        await startMusic();
      } else {
        await stopMusic();
      }
    } catch (_) {}
  }

  Future<void> onAppPaused() => stopMusic();
  Future<void> onAppResumed() => syncMusicWithSettings();

  Future<void> dispose() async {
    await _click.dispose();
    await _music.dispose();
    _initialized = false;
    _musicPlaying = false;
  }
}
