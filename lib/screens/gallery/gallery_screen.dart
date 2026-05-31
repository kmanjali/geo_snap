import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'media_preview_screen.dart';
import 'package:easy_audience_network/easy_audience_network.dart';


class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<FileSystemEntity> mediaFiles = [];
  Set<int> selectedIndexes = {};
  bool isLoading = true;

  bool get isSelectionMode => selectedIndexes.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    setState(() => isLoading = true);

    final dir = await getExternalStorageDirectory();
    final folder = Directory('${dir!.path}/GeoSnap');

    if (folder.existsSync()) {
      mediaFiles = folder
          .listSync()
          .where((e) =>
      e.path.endsWith('.png') || e.path.endsWith('.mp4'))
          .toList()
        ..sort(
              (a, b) =>
              b.statSync().modified.compareTo(a.statSync().modified),
        );
    } else {
      mediaFiles = [];
    }

    selectedIndexes.clear(); // if selection mode exists
    if (mounted) setState(() => isLoading = false);
  }

  // ---------------- SHARE ----------------
  Future<void> _shareSelected() async {
    final files = selectedIndexes
        .map((i) => XFile(mediaFiles[i].path))
        .toList();

    await Share.shareXFiles(
      files,
      text: '',
    );

    setState(() => selectedIndexes.clear());
  }

  // ---------------- DELETE ----------------
  Future<void> _deleteSelected() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete'),
        content: Text(
            'Delete ${selectedIndexes.length} selected item(s)?'),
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
      for (final index in selectedIndexes) {
        await File(mediaFiles[index].path).delete();
      }
      await _loadMedia();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          isSelectionMode
              ? '${selectedIndexes.length} selected'
              : 'Gallery',
        ),
        leading: isSelectionMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            setState(() => selectedIndexes.clear());
          },
        )
            : null,
        actions: isSelectionMode
            ? [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareSelected,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteSelected,
          ),
        ]
            : [],
      ),
      body:Column(
        children:[
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadMedia,
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : mediaFiles.isEmpty
                  ? const Center(
                child: Text(
                  'No media found',
                  style: TextStyle(color: Colors.black),
                ),
              )
                  : GridView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: mediaFiles.length,
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                ),
                itemBuilder: (_, index) {
                  final file =
                  File(mediaFiles[index].path);
                  final isVideo =
                  file.path.endsWith('.mp4');
                  final isSelected =
                  selectedIndexes.contains(index);
            
                  return GestureDetector(
                    onLongPress: () {
                      setState(() {
                        selectedIndexes.add(index);
                      });
                    },
                    onTap: () async {
                      if (isSelectionMode) {
                        setState(() {
                          isSelected
                              ? selectedIndexes.remove(index)
                              : selectedIndexes.add(index);
                        });
                      } else {
                        final deleted = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MediaPreviewScreen(
                              files: mediaFiles.map((e) => File(e.path)).toList(),
                              initialIndex: index,
                            ),
                          ),
                        );
            
                        if (deleted == true) {
                          await _loadMedia();
                        }
            
            
                      }
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        /// IMAGE / VIDEO
                        isVideo
                            ? Container(
                          color: Colors.black26,
                          child: const Icon(
                            Icons.play_circle_fill,
                            color: Colors.black,
                            size: 40,
                          ),
                        )
                            : Image.file(
                          file,
                          fit: BoxFit.cover,
                        ),
            
                        /// VIDEO ICON
                        if (isVideo)
                          const Positioned(
                            bottom: 4,
                            right: 4,
                            child: Icon(
                              Icons.videocam,
                              color: Colors.black,
                              size: 18,
                            ),
                          ),
            
                        /// SELECTION OVERLAY
                        if (isSelected)
                          Container(
                            color: Colors.blue.withOpacity(0.4),
                            child: const Center(
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.black,
                                size: 30,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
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
        ]
      )
    );
  }
}
