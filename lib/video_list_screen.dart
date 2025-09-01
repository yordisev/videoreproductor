import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'models/video_model.dart';
import 'services/video_service.dart';
import 'video_player_screen.dart';
import 'folder_videos_screen.dart';
import 'dart:io';

class VideoListScreen extends StatefulWidget {
  @override
  _VideoListScreenState createState() => _VideoListScreenState();
}

class _VideoListScreenState extends State<VideoListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<VideoModel> _allVideos = [];
  Map<String, List<VideoModel>> _videosByFolder = {};
  bool _isLoading = true;
  VideoModel? _selectedVideo;
  bool _isLongPressed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.storage,
      Permission.manageExternalStorage,
      Permission.videos,
    ].request();

    if (statuses[Permission.storage] == PermissionStatus.granted ||
        statuses[Permission.manageExternalStorage] ==
            PermissionStatus.granted) {
      _loadVideos();
    } else {
      setState(() {
        _isLoading = false;
      });
      _showPermissionDialog();
    }
  }

  Future<void> _loadVideos() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final videos = await VideoService.scanForVideos();

      // Organizar videos por carpeta
      Map<String, List<VideoModel>> videosByFolder = {};
      for (VideoModel video in videos) {
        if (!videosByFolder.containsKey(video.folderName)) {
          videosByFolder[video.folderName] = [];
        }
        videosByFolder[video.folderName]!.add(video);
      }

      setState(() {
        _allVideos = videos;
        _videosByFolder = videosByFolder;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error cargando videos: $e')));
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Permisos Requeridos'),
        content: Text(
          'Se necesitan permisos de almacenamiento para acceder a los videos.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _requestPermissions();
            },
            child: Text('Reintentar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
        ],
      ),
    );
  }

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

  void _onFolderTap(String folderName, List<VideoModel> videos) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            FolderVideosScreen(folderName: folderName, videos: videos),
      ),
    );
  }

  Widget _buildVideoGrid(List<VideoModel> videos) {
    if (videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No se encontraron videos', style: TextStyle(fontSize: 16)),
          ],
        ),
      );
    }

    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      padding: EdgeInsets.all(8),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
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
                        : Icon(Icons.video_file, size: 48, color: Colors.grey),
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

                  // Botón de compartir (solo visible cuando está seleccionado)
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
    );
  }

  Widget _buildFolderGrid() {
    if (_videosByFolder.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No se encontraron carpetas con videos',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    }

    final folders = _videosByFolder.keys.toList();

    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      padding: EdgeInsets.all(8),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        final folderName = folders[index];
        final videos = _videosByFolder[folderName]!;
        final firstVideo = videos.first;

        return GestureDetector(
          onTap: () => _onFolderTap(folderName, videos),
          child: Card(
            elevation: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail de la carpeta (primera imagen)
                Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Imagen de fondo
                      firstVideo.thumbnailPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              child: Image.file(
                                File(firstVideo.thumbnailPath!),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.blue[50],
                                    child: Icon(
                                      Icons.folder,
                                      size: 48,
                                      color: Colors.blue,
                                    ),
                                  );
                                },
                              ),
                            )
                          : Container(
                              color: Colors.blue[50],
                              child: Icon(
                                Icons.folder,
                                size: 48,
                                color: Colors.blue,
                              ),
                            ),

                      // Overlay con icono de carpeta
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.center,
                            colors: [Colors.black54, Colors.transparent],
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.folder,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),

                      // Contador de videos
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${videos.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Info de la carpeta
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folderName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${videos.length} video${videos.length != 1 ? 's' : ''}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      SizedBox(height: 2),
                      Text(
                        _getTotalSize(videos),
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getTotalSize(List<VideoModel> videos) {
    int totalSize = videos.fold(0, (sum, video) => sum + video.size);
    if (totalSize < 1024 * 1024)
      return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    if (totalSize < 1024 * 1024 * 1024)
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(totalSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mis Videos'),
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadVideos),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Todos', icon: Icon(Icons.video_library)),
            Tab(text: 'Carpetas', icon: Icon(Icons.folder)),
          ],
        ),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Escaneando videos...'),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [_buildVideoGrid(_allVideos), _buildFolderGrid()],
            ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
