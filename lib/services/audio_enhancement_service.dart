import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioEnhancementService {
  static final AudioEnhancementService _instance =
      AudioEnhancementService._internal();
  factory AudioEnhancementService() => _instance;
  AudioEnhancementService._internal();

  // Audio enhancement parameters
  double _bassLevel = 0.5;
  double _trebleLevel = 0.5;
  double _gainLevel = 0.5;
  String _currentPreset = 'Normal';

  // Audio player reference
  AudioPlayer? _currentPlayer;

  // Getters
  double get bassLevel => _bassLevel;
  double get trebleLevel => _trebleLevel;
  double get gainLevel => _gainLevel;
  String get currentPreset => _currentPreset;

  // Initialize audio enhancement for a player
  Future<void> initializeEnhancement(AudioPlayer player) async {
    _currentPlayer = player;
    await _loadSettings();
    await _applyAllEffects();
  }

  // Apply bass enhancement
  Future<void> setBass(double level) async {
    _bassLevel = level.clamp(0.0, 1.0);
    await _applyAllEffects();
    await _saveSettings();
  }

  // Apply treble enhancement
  Future<void> setTreble(double level) async {
    _trebleLevel = level.clamp(0.0, 1.0);
    await _applyAllEffects();
    await _saveSettings();
  }

  // Apply gain control
  Future<void> setGain(double level) async {
    _gainLevel = level.clamp(0.0, 1.0);
    await _applyAllEffects();
    await _saveSettings();
  }

  // Apply sound mode preset
  Future<void> applySoundMode(String mode) async {
    _currentPreset = mode;

    switch (mode) {
      case 'Pop':
        _bassLevel = 0.6;
        _trebleLevel = 0.7;
        _gainLevel = 0.6;
        break;
      case 'Rock':
        _bassLevel = 0.8;
        _trebleLevel = 0.6;
        _gainLevel = 0.7;
        break;
      case 'Jazz':
        _bassLevel = 0.4;
        _trebleLevel = 0.8;
        _gainLevel = 0.5;
        break;
      case 'Classical':
        _bassLevel = 0.3;
        _trebleLevel = 0.9;
        _gainLevel = 0.4;
        break;
      case 'Electronic':
        _bassLevel = 0.9;
        _trebleLevel = 0.8;
        _gainLevel = 0.8;
        break;
      case 'Normal':
      default:
        _bassLevel = 0.5;
        _trebleLevel = 0.5;
        _gainLevel = 0.5;
        break;
    }

    await _applyAllEffects();
    await _saveSettings();
  }

  // Reset all enhancements
  Future<void> reset() async {
    _bassLevel = 0.5;
    _trebleLevel = 0.5;
    _gainLevel = 0.5;
    _currentPreset = 'Normal';
    await _applyAllEffects();
    await _saveSettings();
  }

  // Apply all audio effects using available just_audio features
  Future<void> _applyAllEffects() async {
    if (_currentPlayer == null) return;

    try {
      // Calculate enhanced volume based on all parameters
      // Base volume from gain level (0.3 to 1.5 range for noticeable effect)
      double enhancedVolume = 0.3 + (_gainLevel * 1.2);

      // Apply bass boost by increasing volume for bass-heavy content
      // This is a simulation since just_audio doesn't have true EQ
      if (_bassLevel > 0.5) {
        enhancedVolume *= (1.0 + ((_bassLevel - 0.5) * 0.3));
      }

      // Apply treble enhancement
      if (_trebleLevel > 0.5) {
        enhancedVolume *= (1.0 + ((_trebleLevel - 0.5) * 0.2));
      }

      // Clamp final volume
      enhancedVolume = enhancedVolume.clamp(0.1, 1.0);

      // Apply to player
      await _currentPlayer!.setVolume(enhancedVolume);

      // For Android, try to use speed/pitch for frequency simulation
      if (_bassLevel != 0.5 || _trebleLevel != 0.5) {
        // Subtle speed adjustment to simulate frequency changes
        double speedAdjustment = 1.0;

        // Bass emphasis: slightly slower playback
        if (_bassLevel > 0.6) {
          speedAdjustment -= ((_bassLevel - 0.6) * 0.05);
        }

        // Treble emphasis: slightly faster playback
        if (_trebleLevel > 0.6) {
          speedAdjustment += ((_trebleLevel - 0.6) * 0.03);
        }

        speedAdjustment = speedAdjustment.clamp(0.95, 1.05);
        await _currentPlayer!.setSpeed(speedAdjustment);
      } else {
        await _currentPlayer!.setSpeed(1.0);
      }

      print('Applied Audio Enhancement:');
      print('- Bass: ${(_bassLevel * 100).toInt()}%');
      print('- Treble: ${(_trebleLevel * 100).toInt()}%');
      print('- Gain: ${(_gainLevel * 100).toInt()}%');
      print('- Volume: ${(enhancedVolume * 100).toInt()}%');
      print('- Preset: $_currentPreset');
    } catch (e) {
      print('Failed to apply audio effects: $e');
    }
  }

  // Save settings to SharedPreferences
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('audio_bass_level', _bassLevel);
      await prefs.setDouble('audio_treble_level', _trebleLevel);
      await prefs.setDouble('audio_gain_level', _gainLevel);
      await prefs.setString('audio_preset', _currentPreset);
    } catch (e) {
      print('Failed to save audio settings: $e');
    }
  }

  // Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _bassLevel = prefs.getDouble('audio_bass_level') ?? 0.5;
      _trebleLevel = prefs.getDouble('audio_treble_level') ?? 0.5;
      _gainLevel = prefs.getDouble('audio_gain_level') ?? 0.5;
      _currentPreset = prefs.getString('audio_preset') ?? 'Normal';
    } catch (e) {
      print('Failed to load audio settings: $e');
    }
  }

  // Get current settings as map
  Map<String, dynamic> getCurrentSettings() {
    return {
      'bass': _bassLevel,
      'treble': _trebleLevel,
      'gain': _gainLevel,
      'preset': _currentPreset,
    };
  }

  // Load settings from map
  Future<void> loadSettings(Map<String, dynamic> settings) async {
    _bassLevel = (settings['bass'] ?? 0.5).toDouble();
    _trebleLevel = (settings['treble'] ?? 0.5).toDouble();
    _gainLevel = (settings['gain'] ?? 0.5).toDouble();
    _currentPreset = settings['preset'] ?? 'Normal';

    await _applyAllEffects();
    await _saveSettings();
  }

  // Get preset list
  List<String> getAvailablePresets() {
    return ['Normal', 'Pop', 'Rock', 'Jazz', 'Classical', 'Electronic'];
  }

  // Dispose resources
  void dispose() {
    _currentPlayer = null;
  }
}
