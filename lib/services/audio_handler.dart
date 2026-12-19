import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:snortify/models/music_models.dart';
import 'package:snortify/providers/playback_provider.dart';

class AppAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer audioPlayer = AudioPlayer();
  PlaybackProvider? playbackProvider;

  AppAudioHandler() {
    debugPrint('AppAudioHandler: constructor called, creating AudioPlayer');
    _init();
  }

  void _init() {
    debugPrint('AppAudioHandler: setting up audio streams');
    audioPlayer.playbackEventStream.listen((event) {
      _updatePlaybackState();
    }, onError: (e, stack) {
      debugPrint('AppAudioHandler error in playbackEventStream: $e\n$stack');
    });

    audioPlayer.playerStateStream.listen((state) {
      _updatePlaybackState();
    }, onError: (e, stack) {
      debugPrint('AppAudioHandler error in playerStateStream: $e\n$stack');
    });
  }

  void _updatePlaybackState() {
    final playing = audioPlayer.playing;
    final processingState = const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[audioPlayer.processingState] ??
        AudioProcessingState.idle;

    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: processingState,
      playing: playing,
      updatePosition: audioPlayer.position,
      bufferedPosition: audioPlayer.bufferedPosition,
      speed: audioPlayer.speed,
    ));
    debugPrint(
      'AppAudioHandler: published playbackState -> playing: $playing, processingState: $processingState, position: ${audioPlayer.position}',
    );
  }

  void updateSong(Song? song) {
    if (song == null) {
      debugPrint('AppAudioHandler: clearing mediaItem (song is null)');
      mediaItem.add(null);
      return;
    }
    debugPrint(
      'AppAudioHandler: publishing mediaItem for song: "${song.title}" by ${song.artistName}',
    );
    mediaItem.add(MediaItem(
      id: song.id,
      album: song.albumTitle ?? '',
      title: song.title,
      artist: song.artistName ?? 'Unknown Artist',
      duration: song.durationSeconds != null
          ? Duration(seconds: song.durationSeconds!)
          : null,
      artUri: song.coverUrl != null && song.coverUrl!.isNotEmpty
          ? Uri.parse(song.coverUrl!)
          : null,
    ));
  }

  @override
  Future<void> play() async {
    debugPrint('AppAudioHandler: remote command -> play()');
    await audioPlayer.play();
  }

  @override
  Future<void> pause() async {
    debugPrint('AppAudioHandler: remote command -> pause()');
    await audioPlayer.pause();
  }

  @override
  Future<void> skipToNext() async {
    debugPrint('AppAudioHandler: remote command -> skipToNext()');
    await playbackProvider?.playNext();
  }

  @override
  Future<void> skipToPrevious() async {
    debugPrint('AppAudioHandler: remote command -> skipToPrevious()');
    await playbackProvider?.playPrevious();
  }

  @override
  Future<void> seek(Duration position) async {
    debugPrint('AppAudioHandler: remote command -> seek($position)');
    await audioPlayer.seek(position);
  }
}
