import 'dart:io';
import 'package:easy_audience_network/ad/banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

class MediaPreviewScreen extends StatefulWidget {
  final List<File> files;
  final int initialIndex;

  const MediaPreviewScreen({
    super.key,
    required this.files,
    required this.initialIndex,
  });

  @override
  State<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends State<MediaPreviewScreen> {
  late PageController _pageController;
  VideoPlayerController? _videoController;
  int currentIndex = 0;

  File get currentFile => widget.files[currentIndex];
  bool get isVideo => currentFile.path.endsWith('.mp4');

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: currentIndex);
    _loadVideoIfNeeded();
  }

  void _loadVideoIfNeeded() {
    _videoController?.dispose();
    _videoController = null;

    if (isVideo) {
      _videoController = VideoPlayerController.file(currentFile)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _videoController!.play();
          }
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // ---------------- SHARE ----------------
  Future<void> _share() async {
    await Share.shareXFiles(
      [XFile(currentFile.path)],
      text: 'Captured using GeoSnap',
    );
  }

  // ---------------- DELETE ----------------
  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete'),
        content: const Text('Delete this file permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await currentFile.delete();

      widget.files.removeAt(currentIndex);

      if (widget.files.isEmpty) {
        if (mounted) Navigator.pop(context, true);
        return;
      }

      if (currentIndex >= widget.files.length) {
        currentIndex = widget.files.length - 1;
      }

      _pageController.jumpToPage(currentIndex);
      _loadVideoIfNeeded();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('${currentIndex + 1} / ${widget.files.length}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _share,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _delete,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.files.length,
              onPageChanged: (index) {
                currentIndex = index;
                _loadVideoIfNeeded();
                setState(() {});
              },
              itemBuilder: (_, index) {
                final file = widget.files[index];
                final isVideo = file.path.endsWith('.mp4');

                return Center(
                  child: isVideo
                      ? (_videoController != null &&
                      _videoController!.value.isInitialized &&
                      index == currentIndex)
                      ? AspectRatio(
                    aspectRatio:
                    _videoController!.value.aspectRatio,
                    child: VideoPlayer(_videoController!),
                  )
                      : const CircularProgressIndicator()
                      : InteractiveViewer(
                    child: Image.file(file),
                  ),
                );
              },
            ),
          ),
          Container(
            color: Colors.white,
            child:BannerAd(
              placementId:  BannerAd.testPlacementId,
              bannerSize: BannerSize.STANDARD,
              listener: BannerAdListener(
                onLoaded: () => debugPrint('Banner loaded'),
                onError: (code, message) =>
                    debugPrint('Banner error: $code $message'),
              ),
            ),

          ),
        ],
      ),
    );
  }
}
