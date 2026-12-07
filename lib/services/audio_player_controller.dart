import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// Represents the current playback state of the Bhagavad Gita audio.
enum AudioPlaybackState {
  loading,
  playing,
  paused,
  completed,
  error,
}

/// Central controller for the single-track audio player.
///
/// Responsibilities:
/// - Load the bundled audio asset.
/// - Play, pause, seek and restart.
/// - Expose playback position and duration.
/// - Track playback state.
/// - Handle completion and errors.
/// - Own and dispose the underlying AudioPlayer.
class AudioPlayerController extends ChangeNotifier {
  AudioPlayerController();

  final AudioPlayer _audioPlayer = AudioPlayer();

  AudioPlaybackState _state = AudioPlaybackState.loading;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  String? _audioAssetPath;

  bool _isInitialized = false;
  bool _isInitializing = false;
  bool _isDisposed = false;
  bool _operationInProgress = false;

  // Stream subscriptions for cleanup
  StreamSubscription? _durationSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _becomingNoisySubscription;

  AudioPlaybackState get state => _state;
  Duration get duration => _duration;
  Duration get position => _position;

  bool get isLoading => _state == AudioPlaybackState.loading;
  bool get isPlaying => _state == AudioPlaybackState.playing;
  bool get isPaused => _state == AudioPlaybackState.paused;
  bool get isCompleted => _state == AudioPlaybackState.completed;
  bool get hasError => _state == AudioPlaybackState.error;

  bool get isInitialized => _isInitialized;
  bool get isBusy => _operationInProgress;
  double _speed = 1.0;
  bool _isLooping = false;

  double get speed => _speed;
  bool get isLooping => _isLooping;

  /// Sets the playback speed.
  Future<void> setSpeed(double speed) async {
    if (!_canOperate || !_isInitialized || hasError) return;
    try {
      _speed = speed;
      await _audioPlayer.setSpeed(speed);
      notifyListeners();
    } catch (error, stackTrace) {
      _handleOperationError('setSpeed', error, stackTrace);
    }
  }

  /// Toggles single track looping.
  Future<void> toggleLoop() async {
    if (!_canOperate || !_isInitialized || hasError) return;
    try {
      _isLooping = !_isLooping;
      await _audioPlayer.setLoopMode(_isLooping ? LoopMode.one : LoopMode.off);
      notifyListeners();
    } catch (error, stackTrace) {
      _handleOperationError('toggleLoop', error, stackTrace);
    }
  }

  String? get audioAssetPath => _audioAssetPath;

  /// Resets the controller to a clean state.
  ///
  /// This clears error state and resets internal flags
  /// without disposing the controller. The audio asset path
  /// is preserved so recovery can reinitialize with the same asset.
  void reset() {
    _isInitialized = false;
    // Preserve _audioAssetPath for recovery
    _duration = Duration.zero;
    _position = Duration.zero;
    _operationInProgress = false;
    _state = AudioPlaybackState.loading;
  }

  /// Initializes the bundled audio asset.
  ///
  /// Calling initialize repeatedly with the same asset is safe.
  /// If initialization previously failed, it can be retried.
  Future<void> initialize(String audioAssetPath) async {
    if (_isDisposed) {
      throw StateError('AudioPlayerController has been disposed.');
    }

    if (_isInitialized && _audioAssetPath == audioAssetPath) {
      return;
    }

    // If already initializing, wait for completion
    if (_isInitializing) {
      return;
    }

    // If in error state, reset before retrying
    if (hasError && _audioAssetPath == audioAssetPath) {
      reset();
    }

    _isInitializing = true;
    _operationInProgress = true;
    _setState(AudioPlaybackState.loading);

    try {
      await _detachListeners();

      _audioAssetPath = audioAssetPath;

      if (!kIsWeb) {
        // Configure audio session for media playback, focus, and interruptions.
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.music());
      }

      // Use setAsset() — the correct API for Flutter bundled assets.
      // The tag: MediaItem is required by just_audio_background for media
      // session / notification metadata.
      // On web, skip the MediaItem tag entirely since just_audio_background
      // is an Android/iOS-only package and can cause errors on web.
      if (kIsWeb) {
        await _audioPlayer.setAsset(audioAssetPath);
      } else {
        await _audioPlayer.setAsset(
          audioAssetPath,
          tag: MediaItem(
            id: audioAssetPath,
            title: 'Bhagavad Gita',
            artist: 'Bhagavad Gita',
            album: 'Bhagavad Gita',
            artUri: Uri.parse('asset:///assets/artwork.png'),
          ),
        );
      }

      if (_isDisposed) {
        return;
      }

      _isInitialized = true;
      _position = Duration.zero;

      _attachListeners();

      _setState(AudioPlaybackState.paused);
    } catch (error, stackTrace) {
      _isInitialized = false;
      _audioAssetPath = null;
      _duration = Duration.zero;
      _position = Duration.zero;
      _operationInProgress = false;

      if (!_isDisposed) {
        _setState(AudioPlaybackState.error);
      }

      debugPrint(
        'AudioPlayerController: initialization failed: $error',
      );
      debugPrint('$stackTrace');

      throw AudioInitializationException(
        'Failed to initialize audio.',
        originalError: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isInitializing = false;
      _operationInProgress = false;
    }
  }

  /// Starts or resumes playback.
  ///
  /// If the track has completed, playback starts again from the beginning.
  Future<void> play() async {
    if (!_canOperate) {
      return;
    }

    // Don't start if not initialized or in error state
    if (!_isInitialized || hasError) {
      return;
    }

    // If already playing, nothing to do
    if (isPlaying) {
      return;
    }

    try {
      // If completed, restart from beginning
      if (isCompleted) {
        await _audioPlayer.seek(Duration.zero);
        if (_isDisposed) {
          return;
        }
        _position = Duration.zero;
      }

      // _audioPlayer.play() completes when playback pauses, stops, or finishes;
      // _playerStateSubscription updates _state via playerStateStream.
      await _audioPlayer.play();
    } catch (error, stackTrace) {
      _handleOperationError('play', error, stackTrace);
    }
  }

  /// Pauses playback.
  Future<void> pause() async {
    if (!_canOperate) {
      return;
    }

    // If not initialized, in error state, or not playing, nothing to do
    if (!_isInitialized || hasError || !isPlaying) {
      return;
    }

    try {
      await _audioPlayer.pause();

      if (_isDisposed) {
        return;
      }

      _setState(AudioPlaybackState.paused);
    } catch (error, stackTrace) {
      _handleOperationError('pause', error, stackTrace);
    }
  }

  /// Toggles between play and pause.
  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  /// Seeks to the requested position.
  ///
  /// The requested value is automatically clamped between zero
  /// and the known track duration.
  Future<void> seek(Duration requestedPosition) async {
    if (!_canOperate) {
      return;
    }

    // Don't seek if not initialized or in error state
    if (!_isInitialized || hasError) {
      return;
    }

    // Don't seek while loading
    if (isLoading) {
      return;
    }

    final target = _clampPosition(requestedPosition);

    try {
      await _audioPlayer.seek(target);

      if (_isDisposed) {
        return;
      }

      _position = target;

      // Seeking away from the end means the track is no longer completed.
      if (isCompleted && target < _duration) {
        _setState(AudioPlaybackState.paused);
      } else {
        notifyListeners();
      }
    } catch (error, stackTrace) {
      _handleOperationError('seek', error, stackTrace);
    }
  }

  /// Restarts the track from the beginning and starts playback.
  ///
  /// This is useful when the track has completed and the user wants to replay.
  Future<void> restart() async {
    if (!_canOperate) {
      return;
    }

    // Don't restart if not initialized, in error state, or not completed
    if (!_isInitialized || hasError || !isCompleted) {
      return;
    }

    try {
      await _audioPlayer.seek(Duration.zero);

      if (_isDisposed) {
        return;
      }

      _position = Duration.zero;

      // _audioPlayer.play() completes when playback pauses, stops, or finishes;
      // _playerStateSubscription updates _state via playerStateStream.
      await _audioPlayer.play();
    } catch (error, stackTrace) {
      _handleOperationError('restart', error, stackTrace);
    }
  }

  /// Stops playback and resets the position.
  Future<void> stop() async {
    if (!_canOperate) {
      return;
    }

    // Don't stop if not initialized or in error state
    if (!_isInitialized || hasError) {
      return;
    }

    try {
      await _audioPlayer.stop();

      if (_isDisposed) {
        return;
      }

      _position = Duration.zero;
      _setState(AudioPlaybackState.paused);
    } catch (error, stackTrace) {
      _handleOperationError('stop', error, stackTrace);
    }
  }

  /// Attempts to recover from an error state by reinitializing
  /// the previously configured audio asset.
  ///
  /// Returns true if recovery was started successfully.
  /// The recovery process is asynchronous - the controller will
  /// transition through loading state during recovery.
  Future<bool> tryRecover() async {
    if (!_isDisposed && hasError && _audioAssetPath != null) {
      reset();
      try {
        await initialize(_audioAssetPath!);
        return true;
      } on AudioInitializationException {
        // Initialization failed, stay in error state
        return false;
      } catch (e) {
        // Unexpected error, stay in error state
        return false;
      }
    }
    return false;
  }

  void _attachListeners() {
    // Duration changed
    _durationSubscription = _audioPlayer.durationStream.listen((duration) {
      if (_isDisposed || duration == null) return;

      _duration = duration;

      // Clamp current position to new duration
      if (_position > duration) {
        _position = duration;
      }

      notifyListeners();
    });

    // Position changed (synchronized with internal and external seeks)
    _positionSubscription = _audioPlayer.positionStream.listen((position) {
      if (_isDisposed) return;

      _position = _clampPosition(position);

      // If an external seek (e.g. from notification slider or lock screen)
      // moves away from the end, update completed state.
      if (isCompleted && _position < _duration) {
        _setState(_audioPlayer.playing
            ? AudioPlaybackState.playing
            : AudioPlaybackState.paused);
      } else {
        notifyListeners();
      }
    });

    // Track combined player state for synchronized play/pause/loading/completion
    // across in-app controls, external media session (lock screen / notification),
    // Bluetooth devices, and Android audio focus interruptions.
    _playerStateSubscription =
        _audioPlayer.playerStateStream.listen((playerState) {
      if (_isDisposed) return;

      final playing = playerState.playing;
      final processingState = playerState.processingState;

      if (processingState == ProcessingState.loading ||
          processingState == ProcessingState.buffering) {
        if (_state != AudioPlaybackState.loading) {
          _setState(AudioPlaybackState.loading);
        }
      } else if (processingState == ProcessingState.completed) {
        _position = _duration;
        _setState(AudioPlaybackState.completed);
        // Pause underlying player on completion to keep external media controls
        // (notification / lock screen / Bluetooth) synchronized to Play state.
        if (playing) {
          _audioPlayer.pause();
        }
      } else if (processingState == ProcessingState.ready ||
          processingState == ProcessingState.idle) {
        if (playing) {
          _setState(AudioPlaybackState.playing);
        } else {
          // If we are at the end, remain completed unless seeked
          if (!isCompleted) {
            _setState(AudioPlaybackState.paused);
          }
        }
      }
    });

    // Headphone / Bluetooth disconnect (becoming noisy) handler
    if (!kIsWeb) {
      AudioSession.instance.then((session) {
        if (_isDisposed) return;
        _becomingNoisySubscription =
            session.becomingNoisyEventStream.listen((_) {
          if (_isDisposed) return;
          pause();
        });
      });
    }
  }

  Future<void> _detachListeners() async {
    await _durationSubscription?.cancel();
    await _positionSubscription?.cancel();
    await _playerStateSubscription?.cancel();
    await _becomingNoisySubscription?.cancel();

    _durationSubscription = null;
    _positionSubscription = null;
    _playerStateSubscription = null;
    _becomingNoisySubscription = null;
  }

  Duration _clampPosition(Duration value) {
    if (value < Duration.zero) {
      return Duration.zero;
    }

    if (_duration > Duration.zero && value > _duration) {
      return _duration;
    }

    return value;
  }

  bool get _canOperate => !_isDisposed;

  void _setState(AudioPlaybackState state) {
    if (_isDisposed) {
      return;
    }

    _state = state;
    notifyListeners();
  }

  void _handleOperationError(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    if (_isDisposed) {
      return;
    }

    debugPrint(
      'AudioPlayerController: $operation failed: $error',
    );
    debugPrint('$stackTrace');

    _operationInProgress = false;
    _setState(AudioPlaybackState.error);
  }

  @override
  void dispose() {
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;
    _operationInProgress = false;

    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _becomingNoisySubscription?.cancel();

    _durationSubscription = null;
    _positionSubscription = null;
    _playerStateSubscription = null;
    _becomingNoisySubscription = null;

    _audioPlayer.dispose();

    super.dispose();
  }
}

/// Thrown when the audio player cannot initialize its audio source.
class AudioInitializationException implements Exception {
  final String message;
  final Object? originalError;
  final StackTrace? stackTrace;

  const AudioInitializationException(
    this.message, {
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() {
    if (originalError == null) {
      return 'AudioInitializationException: $message';
    }

    return 'AudioInitializationException: $message '
        'Original error: $originalError';
  }
}
