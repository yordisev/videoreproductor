import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'models/video_model.dart';
import 'dart:io';

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;

  const VideoPlayerScreen({Key? key, required this.video}) : super(key: key);

  @override
  _VideoPlayerScreenState createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;
  bool _isPlaying = false;
  bool _showControls = true;
  bool _isFullScreen = false;
  double _currentPosition = 0.0;
  String _currentTime = "00:00";
  String _totalTime = "00:00";

  @override
  void initState() {
    super.initState();
    _initializeVideoPlayer();
  }

  Future<void> _initializeVideoPlayer() async {
    _controller = VideoPlayerController.file(File(widget.video.path));

    await _controller.initialize();

    _controller.addListener(() {
      if (mounted) {
        setState(() {
          _currentPosition = _controller.value.position.inMilliseconds
              .toDouble();
          _currentTime = _formatDuration(_controller.value.position);
          _totalTime = _formatDuration(_controller.value.duration);
          _isPlaying = _controller.value.isPlaying;
        });
      }
    });

    setState(() {});
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
    } else {
      return "$twoDigitMinutes:$twoDigitSeconds";
    }
  }

  void _togglePlayPause() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  void _seekTo(double milliseconds) {
    final position = Duration(milliseconds: milliseconds.toInt());
    _controller.seekTo(position);
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });

    // Auto-hide controls after 3 seconds
    if (_showControls) {
      Future.delayed(Duration(seconds: 3), () {
        if (mounted && _isPlaying) {
          setState(() {
            _showControls = false;
          });
        }
      });
    }
  }

  void _toggleFullScreen() {
    setState(() {
      _isFullScreen = !_isFullScreen;
    });

    if (_isFullScreen) {
      // Entrar a pantalla completa
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      // Salir de pantalla completa
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _isFullScreen
          ? null
          : AppBar(
              title: Text(
                widget.video.name,
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.black,
              iconTheme: IconThemeData(color: Colors.white),
            ),
      body: _controller.value.isInitialized
          ? WillPopScope(
              onWillPop: () async {
                if (_isFullScreen) {
                  _toggleFullScreen();
                  return false;
                }
                return true;
              },
              child: GestureDetector(
                onTap: _toggleControls,
                child: Stack(
                  children: [
                    // Video Player
                    Center(
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: VideoPlayer(_controller),
                      ),
                    ),

                    // Controls Overlay
                    if (_showControls)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black54,
                              Colors.transparent,
                              Colors.transparent,
                              Colors.black54,
                            ],
                          ),
                        ),
                        child: Column(
                          children: [
                            // Top info bar (solo visible si no es pantalla completa)
                            if (!_isFullScreen)
                              Container(
                                padding: EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.video.name,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            '${widget.video.sizeFormatted} • ${widget.video.folderName}',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Back button for fullscreen
                            if (_isFullScreen)
                              Align(
                                alignment: Alignment.topLeft,
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: IconButton(
                                    onPressed: _toggleFullScreen,
                                    icon: Icon(
                                      Icons.arrow_back,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),

                            Spacer(),

                            // Play/Pause button center
                            Center(
                              child: GestureDetector(
                                onTap: _togglePlayPause,
                                child: Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isPlaying ? Icons.pause : Icons.play_arrow,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                            ),

                            Spacer(),

                            // Bottom controls
                            Container(
                              padding: EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  // Progress bar
                                  Row(
                                    children: [
                                      Text(
                                        _currentTime,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Expanded(
                                        child: Slider(
                                          value: _currentPosition.clamp(
                                            0.0,
                                            _controller
                                                .value
                                                .duration
                                                .inMilliseconds
                                                .toDouble(),
                                          ),
                                          min: 0.0,
                                          max: _controller
                                              .value
                                              .duration
                                              .inMilliseconds
                                              .toDouble(),
                                          onChanged: (value) {
                                            setState(() {
                                              _currentPosition = value;
                                            });
                                          },
                                          onChangeEnd: (value) {
                                            _seekTo(value);
                                          },
                                          activeColor: Colors.blue,
                                          inactiveColor: Colors.white30,
                                        ),
                                      ),
                                      Text(
                                        _totalTime,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Control buttons
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      // Retroceder 10 segundos
                                      IconButton(
                                        onPressed: () {
                                          final newPosition =
                                              _controller.value.position -
                                              Duration(seconds: 10);
                                          _controller.seekTo(
                                            newPosition > Duration.zero
                                                ? newPosition
                                                : Duration.zero,
                                          );
                                        },
                                        icon: Icon(
                                          Icons.replay_10,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),

                                      // Play/Pause
                                      IconButton(
                                        onPressed: _togglePlayPause,
                                        icon: Icon(
                                          _isPlaying
                                              ? Icons.pause
                                              : Icons.play_arrow,
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                      ),

                                      // Adelantar 10 segundos
                                      IconButton(
                                        onPressed: () {
                                          final newPosition =
                                              _controller.value.position +
                                              Duration(seconds: 10);
                                          final maxDuration =
                                              _controller.value.duration;
                                          _controller.seekTo(
                                            newPosition < maxDuration
                                                ? newPosition
                                                : maxDuration,
                                          );
                                        },
                                        icon: Icon(
                                          Icons.forward_10,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),

                                      // Botón de pantalla completa
                                      IconButton(
                                        onPressed: _toggleFullScreen,
                                        icon: Icon(
                                          _isFullScreen
                                              ? Icons.fullscreen_exit
                                              : Icons.fullscreen,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            )
          : Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
    );
  }

  @override
  void dispose() {
    // Restaurar orientaciones cuando se cierre la pantalla
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _controller.dispose();
    super.dispose();
  }
}
