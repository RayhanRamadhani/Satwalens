import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../bookmark/presentation/cubit/bookmark_cubit.dart';
import '../../../bookmark/presentation/cubit/bookmark_state.dart';
import '../../../bookmark/presentation/pages/bookmarks_page.dart';
import '../../domain/detection.dart';
import '../bloc/live_scan_bloc.dart';
import '../bloc/photo_cubit.dart';
import '../widgets/box_overlay.dart';
import 'animal_detail_page.dart';

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({super.key});

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection _lensDirection = CameraLensDirection.back;
  String? _error;
  late final LiveScanBloc _liveBloc;
  late final PhotoCubit _photoCubit;
  late final BookmarkCubit _bookmarks;
  late final AnimationController _beamController;

  bool _isPhotoMode = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _liveBloc = LiveScanBloc(sl(), sl(), sl());
    _photoCubit = PhotoCubit(sl(), sl());
    _bookmarks = sl<BookmarkCubit>()..ensureLoaded();
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera({CameraLensDirection? direction}) async {
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        setState(() => _error = 'Kamera tidak tersedia di perangkat ini');
        return;
      }

      final targetDir = direction ?? _lensDirection;
      final cam = _cameras.firstWhere(
        (c) => c.lensDirection == targetDir,
        orElse: () => _cameras.first,
      );
      _lensDirection = cam.lensDirection;

      final old = _controller;
      if (old != null) {
        if (mounted) setState(() => _controller = null);
        if (old.value.isStreamingImages) {
          await old.stopImageStream().catchError((_) {});
        }
        await old.dispose();
      }

      final c = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.startImageStream(
          (f) => _liveBloc.add(FrameReceived(f, cam.sensorOrientation)));
      setState(() {
        _controller = c;
        _error = null;
      });
    } on CameraException catch (e) {
      setState(() => _error = 'Kamera gagal: ${e.description ?? e.code}');
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    final c = _controller;
    if (c != null) {
      c.stopImageStream().catchError((_) {}).whenComplete(c.dispose);
    }
    _beamController.dispose();
    _liveBloc.close();
    _photoCubit.close();
    super.dispose();
  }

  void _openDetail(Detection d) {
    if (d.status != DetectionStatus.recognized || d.info == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnimalDetailPage(
          info: d.info!,
          confidence: d.confidence ?? 0.0,
        ),
      ),
    );
  }

  void _openBookmarks() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BookmarksPage()),
    );
  }

  Future<void> _pickFromGallery() async {
    final c = _controller;
    if (c != null && c.value.isStreamingImages) {
      await c.stopImageStream().catchError((_) {});
    }
    setState(() => _isPhotoMode = true);
    await _photoCubit.pick(ImageSource.gallery);
    if (mounted && _photoCubit.state.imagePath == null) {
      await _resumeLiveCamera();
    }
  }

  Future<void> _resumeLiveCamera() async {
    _photoCubit.reset();
    final c = _controller;
    if (c != null && c.value.isInitialized) {
      if (!c.value.isStreamingImages) {
        await c.startImageStream((f) =>
            _liveBloc.add(FrameReceived(f, c.description.sensorOrientation)));
      }
      if (mounted) {
        setState(() {
          _isPhotoMode = false;
          _error = null;
        });
      }
      return;
    }
    if (mounted) setState(() => _isPhotoMode = false);
    await _initCamera(direction: _lensDirection);
  }

  Future<void> _takePhotoOrCapture() async {
    if (_isCapturing) return;
    if (_isPhotoMode) {
      await _resumeLiveCamera();
      return;
    }

    final c = _controller;
    if (c == null || !c.value.isInitialized) return;

    setState(() => _isCapturing = true);
    try {
      if (c.value.isStreamingImages) {
        await c.stopImageStream().catchError((_) {});
      }
      final pic = await c.takePicture();
      if (!mounted) return;
      setState(() => _isPhotoMode = true);
      await _photoCubit.processFile(pic.path);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Gagal memotret: $e');
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _switchCamera() async {
    final nextDir = _lensDirection == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    _photoCubit.reset();
    setState(() => _isPhotoMode = false);
    await _initCamera(direction: nextDir);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _liveBloc),
        BlocProvider.value(value: _photoCubit),
      ],
      child: Scaffold(
        backgroundColor: AppColors.darkCameraBg,
        body: BlocBuilder<LiveScanBloc, LiveScanState>(
          builder: (context, liveState) {
            return BlocBuilder<PhotoCubit, PhotoState>(
              builder: (context, photoState) {
                final activeDetections = _isPhotoMode
                    ? photoState.detections
                    : liveState.detections;

                Detection? primaryRecognized;
                for (final d in activeDetections) {
                  if (d.status == DetectionStatus.recognized && d.info != null) {
                    primaryRecognized = d;
                    break;
                  }
                }

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Camera Preview or Photo Preview
                    if (_isPhotoMode)
                      _buildPhotoPreview(photoState)
                    else
                      _buildCameraPreview(liveState),

                    // 2. AR Viewfinder Overlay (when no recognized detection yet)
                    if (primaryRecognized == null &&
                        !(_isPhotoMode && photoState.imagePath != null))
                      Center(
                        child: _ArViewfinderOverlay(
                          beamAnimation: _beamController,
                        ),
                      ),

                    // 3. Top Header Bar
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: EdgeInsets.only(
                          top: MediaQuery.of(context).padding.top + 10,
                          bottom: 14,
                          left: 20,
                          right: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.25),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // App Logo Pill
                            Container(
                              height: 40,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              decoration: BoxDecoration(
                                color: AppColors.yellowSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.yellowBorder,
                                  width: 1.5,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '🔍 SatwaLens',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.yellowText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Bookmark Button
                            BlocBuilder<BookmarkCubit, BookmarkState>(
                              bloc: _bookmarks,
                              builder: (context, bookmarkState) =>
                                  GestureDetector(
                                onTap: _openBookmarks,
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.only(
                                      left: 6, right: 8, top: 4, bottom: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: AppColors.yellowBorder,
                                      width: 2.0,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: AppColors.yellowBadge,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.yellowBorder,
                                            width: 1.0,
                                          ),
                                        ),
                                        child: const Center(
                                          child: Text(
                                            '⭐',
                                            style: TextStyle(fontSize: 15),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Bookmark',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        constraints:
                                            const BoxConstraints(minWidth: 28),
                                        height: 24,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceMuted,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColors.borderLight,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${bookmarkState.items.length}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 4. Floating Animal Card + Beacon (when recognized)
                    if (primaryRecognized != null)
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 82,
                        left: 24,
                        right: 24,
                        child: _FloatingAnimalCard(
                          detection: primaryRecognized,
                          onOpenDetail: () => _openDetail(primaryRecognized!),
                        ),
                      ),

                    // 5. Bottom Control Dock
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: MediaQuery.of(context).padding.bottom + 18,
                      child: Container(
                        height: 130,
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.93),
                          borderRadius: BorderRadius.circular(40),
                          border: Border.all(
                            color: AppColors.borderLight,
                            width: 2.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                // Gallery Button
                                _DockCircleButton(
                                  emoji: '🖼️',
                                  onTap: _pickFromGallery,
                                ),
                                // Shutter Button
                                GestureDetector(
                                  onTap: _takePhotoOrCapture,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      color: AppColors.green,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.greenDark,
                                        width: 4.0,
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 52,
                                        height: 52,
                                        decoration: const BoxDecoration(
                                          color: AppColors.white,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Camera Switch Button
                                _DockCircleButton(
                                  emoji: '🔄',
                                  onTap: _switchCamera,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _isPhotoMode
                                  ? '● Foto Diam • Ketuk tombol hijau untuk Live'
                                  : '● Mode: Deteksi Langsung (${_lensDirection == CameraLensDirection.front ? 'Kamera Depan' : 'Kamera Belakang'})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildCameraPreview(LiveScanState s) {
    final c = _controller;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.white, fontSize: 14),
          ),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.arGreen),
      );
    }
    return Center(
      child: AspectRatio(
        aspectRatio: 1 / c.value.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(c),
            BoxOverlay(
              detections: s.detections,
              imageSize: s.imageSize,
              onTap: _openDetail,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPreview(PhotoState s) {
    if (s.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.arGreen),
      );
    }
    if (s.imagePath == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            s.message ?? 'Pilih foto dari galeri atau ambil foto hewan',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.white, fontSize: 14),
          ),
        ),
      );
    }
    return Center(
      child: AspectRatio(
        aspectRatio: s.imageSize.width / s.imageSize.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(File(s.imagePath!), fit: BoxFit.fill),
            BoxOverlay(
              detections: s.detections,
              imageSize: s.imageSize,
              onTap: _openDetail,
            ),
          ],
        ),
      ),
    );
  }
}

class _DockCircleButton extends StatelessWidget {
  const _DockCircleButton({required this.emoji, required this.onTap});

  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.borderSlate,
            width: 2.0,
          ),
        ),
        child: Center(
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
  }
}

class _ArViewfinderOverlay extends StatelessWidget {
  const _ArViewfinderOverlay({required this.beamAnimation});

  final Animation<double> beamAnimation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      height: 290,
      decoration: BoxDecoration(
        color: AppColors.arGreen.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: AppColors.arGreen.withValues(alpha: 0.50),
          width: 2.0,
        ),
      ),
      child: Stack(
        children: [
          // Corner Brackets
          const Positioned(top: 14, left: 14, child: _CornerBracket(tl: true)),
          const Positioned(top: 14, right: 14, child: _CornerBracket(tr: true)),
          const Positioned(bottom: 14, left: 14, child: _CornerBracket(bl: true)),
          const Positioned(bottom: 14, right: 14, child: _CornerBracket(br: true)),
          // Animated Radar Scan Beam
          AnimatedBuilder(
            animation: beamAnimation,
            builder: (context, _) {
              final top = 36.0 + beamAnimation.value * 214.0;
              return Positioned(
                top: top,
                left: 24,
                right: 24,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.arGreen.withValues(alpha: 0.80),
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.arGreen.withValues(alpha: 0.60),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({
    this.tl = false,
    this.tr = false,
    this.bl = false,
    this.br = false,
  });

  final bool tl, tr, bl, br;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.arGreen, width: 3.5);
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        border: Border(
          top: (tl || tr) ? side : BorderSide.none,
          bottom: (bl || br) ? side : BorderSide.none,
          left: (tl || bl) ? side : BorderSide.none,
          right: (tr || br) ? side : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft: tl ? const Radius.circular(10) : Radius.zero,
          topRight: tr ? const Radius.circular(10) : Radius.zero,
          bottomLeft: bl ? const Radius.circular(10) : Radius.zero,
          bottomRight: br ? const Radius.circular(10) : Radius.zero,
        ),
      ),
    );
  }
}

class _FloatingAnimalCard extends StatelessWidget {
  const _FloatingAnimalCard({
    required this.detection,
    required this.onOpenDetail,
  });

  final Detection detection;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final info = detection.info!;
    final diet = DietStyle.of(info.diet);
    final pct = ((detection.confidence ?? 0) * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onOpenDetail,
          child: Container(
            height: 76,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(38),
              border: Border.all(
                color: AppColors.greenBorder,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Card Avatar
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.yellowSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.yellowBorderSoft,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      info.emoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Name & Tags
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.nameId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              height: 22,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 7),
                              decoration: BoxDecoration(
                                color: diet.bg,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: diet.border),
                              ),
                              child: Center(
                                child: Text(
                                  '${diet.emoji} ${diet.label}',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: diet.text,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              height: 22,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 7),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Center(
                                child: Text(
                                  '$pct% Cocok',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSlate,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // CTA Detail Button
                Container(
                  width: 56,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.greenDark,
                      width: 1.5,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'Buka ➔',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Beacon Stem + Pulse Dot
        Container(
          width: 2,
          height: 24,
          color: AppColors.green,
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.arGreen.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.arGreen.withValues(alpha: 0.50),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.white,
                  width: 2.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
