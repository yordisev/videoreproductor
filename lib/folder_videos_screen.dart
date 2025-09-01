import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:share_plus/share_plus.dart';
import 'models/video_model.dart';
import 'video_player_screen.dart';
import 'dart:io';

class FolderVideosScreen extends StatefulWidget {
  final String folderName;
  final List<VideoModel> videos;

  const FolderVideosScreen({
    Key? key,
    required this.folderName,
    required this.videos,
  }) : super(key: key);

  @override
  _FolderVideosScreenState createState() => _FolderVideosScreenState();
}

class _FolderVideosScreenState extends State<FolderVideosScreen> {
  VideoModel? _selectedVideo;
  bool _isLongPressed = false;

  void _onVideoTap(VideoModel video) {
    if (_isLongPressed) {
      setState(() {
        _isLongPressed = false;
        _selectedVideo = null;
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => VideoPlayerScreen(video: video)),
    );
  }

  void _onVideoLongPress(VideoModel video) {
    setState(() {
      _isLongPressed = true;
      _selectedVideo = video;
    });
  }

  void _shareVideo(VideoModel video) {
    Share.shareXFiles([
      XFile(video.path),
    ], text: 'Compartir video: ${video.name}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.folderName),
        // subtitle: Text(
        //   '${widget.videos.length} video${widget.videos.length != 1 ? 's' : ''}',
        // ),
      ),
      body: MasonryGridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        padding: EdgeInsets.all(8),
        itemCount: widget.videos.length,
        itemBuilder: (context, index) {
          final video = widget.videos[index];
          final isSelected = _selectedVideo == video;

          return GestureDetector(
            onTap: () => _onVideoTap(video),
            onLongPress: () => _onVideoLongPress(video),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? Border.all(color: Colors.blue, width: 2)
                    : null,
              ),
              child: Card(
                elevation: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail
                    Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                      ),
                      child: video.thumbnailPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              child: Image.file(
                                File(video.thumbnailPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.video_file,
                                    size: 48,
                                    color: Colors.grey,
                                  );
                                },
                              ),
                            )
                          : Icon(
                              Icons.video_file,
                              size: 48,
                              color: Colors.grey,
                            ),
                    ),

                    // Info del video
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 12,
                                color: Colors.grey,
                              ),
                              SizedBox(width: 2),
                              Text(
                                video.durationFormatted,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.storage, size: 12, color: Colors.grey),
                              SizedBox(width: 2),
                              Text(
                                video.sizeFormatted,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Botón de compartir
                    if (isSelected)
                      Container(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _shareVideo(video),
                          icon: Icon(Icons.share, size: 16),
                          label: Text(
                            'Compartir',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
