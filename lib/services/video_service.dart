import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:video_player/video_player.dart';
import '../models/video_model.dart';

class VideoService {
  static final List<String> videoExtensions = [
    '.mp4',
    '.mkv',
    '.avi',
    '.mov',
    '.wmv',
    '.flv',
    '.webm',
    '.m4v',
    '.3gp',
    '.ts',
    '.mpg',
    '.mpeg',
  ];

  static Future<List<VideoModel>> scanForVideos() async {
    List<VideoModel> videos = [];

    // Directorios principales de Android
    List<String> searchPaths = [
      '/storage/emulated/0/Movies',
      '/storage/emulated/0/DCIM/Camera',
      '/storage/emulated/0/Pictures',
      '/storage/emulated/0/Download',
      '/storage/emulated/0/Downloads',
      '/storage/emulated/0/WhatsApp/Media/WhatsApp Video',
      '/storage/emulated/0/Android/data/com.whatsapp/files/WhatsApp/Media/WhatsApp Video',
      '/storage/emulated/0/Telegram',
      '/storage/emulated/0/TelegramX',
    ];

    // Agregar almacenamiento externo si existe
    try {
      final externalDirs = await getExternalStorageDirectories();
      if (externalDirs != null) {
        for (var dir in externalDirs) {
          searchPaths.add(dir.path);
        }
      }
    } catch (e) {
      print('Error obteniendo directorios externos: $e');
    }

    // Escanear cada directorio
    for (String path in searchPaths) {
      try {
        final directory = Directory(path);
        if (await directory.exists()) {
          print('Escaneando directorio: $path');
          await _scanDirectory(directory, videos);
        }
      } catch (e) {
        print('Error escaneando directorio $path: $e');
      }
    }

    print('Total de videos encontrados: ${videos.length}');

    // Generar miniaturas en lotes pequeños para evitar problemas de memoria
    await _generateThumbnails(videos);

    return videos;
  }

  static Future<void> _generateThumbnails(List<VideoModel> videos) async {
    try {
      final tempDir = await getTemporaryDirectory();

      // Procesar en lotes de 5 videos a la vez
      for (int i = 0; i < videos.length; i += 5) {
        final batch = videos.skip(i).take(5).toList();
        await Future.wait(
          batch.map((video) => _generateSingleThumbnail(video, tempDir.path)),
          eagerError: false,
        );

        // Pequeña pausa entre lotes
        await Future.delayed(Duration(milliseconds: 100));
      }
    } catch (e) {
      print('Error generando miniaturas: $e');
    }
  }

  static Future<void> _generateSingleThumbnail(
    VideoModel video,
    String tempPath,
  ) async {
    try {
      final thumbnail = await VideoThumbnail.thumbnailFile(
        video: video.path,
        thumbnailPath: tempPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 200,
        quality: 60,
        timeMs: 1000, // Miniatura del segundo 1
      );
      video.thumbnailPath = thumbnail;
    } catch (e) {
      print('Error generando miniatura para ${video.name}: $e');
      // No asignar thumbnail si hay error
    }
  }

  static Future<void> _scanDirectory(
    Directory directory,
    List<VideoModel> videos,
  ) async {
    try {
      await for (FileSystemEntity entity in directory.list(recursive: false)) {
        if (entity is File) {
          if (_isVideoFile(entity.path)) {
            try {
              final videoModel = await _createVideoModel(entity);
              if (videoModel != null) {
                videos.add(videoModel);
              }
            } catch (e) {
              print('Error procesando video ${entity.path}: $e');
            }
          }
        } else if (entity is Directory) {
          // Recursivamente escanear subdirectorios
          try {
            await _scanDirectory(entity, videos);
          } catch (e) {
            print('Error escaneando subdirectorio ${entity.path}: $e');
          }
        }
      }
    } catch (e) {
      print('Error listando directorio ${directory.path}: $e');
    }
  }

  static bool _isVideoFile(String filePath) {
    final extension = '.' + filePath.toLowerCase().split('.').last;
    return videoExtensions.contains(extension);
  }

  static Future<VideoModel?> _createVideoModel(File file) async {
    try {
      final stat = await file.stat();
      final duration = await _getVideoDuration(file.path);

      // Solo procesar si el archivo tiene una duración válida
      if (duration.inMilliseconds > 0) {
        return VideoModel(
          path: file.path,
          name: file.path.split('/').last,
          folderName: file.parent.path.split('/').last,
          size: stat.size,
          duration: duration,
          lastModified: stat.modified,
        );
      }
    } catch (e) {
      print('Error creando modelo para ${file.path}: $e');
    }
    return null;
  }

  static Future<Duration> _getVideoDuration(String videoPath) async {
    VideoPlayerController? controller;
    try {
      controller = VideoPlayerController.file(File(videoPath));
      await controller.initialize();
      final duration = controller.value.duration;
      return duration;
    } catch (e) {
      print('Error obteniendo duración del video $videoPath: $e');
      return Duration.zero;
    } finally {
      await controller?.dispose();
    }
  }
}
