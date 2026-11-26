import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di.dart';
import '../bloc/live_scan_bloc.dart';
import '../widgets/animal_sheet.dart';
import '../widgets/box_overlay.dart';

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({super.key});

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  CameraController? _controller;
  String? _error;
  late final LiveScanBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = LiveScanBloc(sl(), sl(), sl());
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cams = await availableCameras();
      final cam = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final c = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup:
            Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.startImageStream(
          (f) => _bloc.add(FrameReceived(f, cam.sensorOrientation)));
      setState(() => _controller = c);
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
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Kamera Langsung')),
      body: _error != null
          ? Center(child: Text(_error!))
          : (c == null || !c.value.isInitialized)
              ? const Center(child: CircularProgressIndicator())
              : BlocProvider.value(
                  value: _bloc,
                  child: BlocBuilder<LiveScanBloc, LiveScanState>(
                    builder: (context, s) => Stack(
                      children: [
                        Center(
                          child: AspectRatio(
                            // preview portrait = kebalikan rasio sensor (landscape)
                            aspectRatio: 1 / c.value.aspectRatio,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CameraPreview(c),
                                BoxOverlay(
                                  detections: s.detections,
                                  imageSize: s.imageSize,
                                  onTap: (d) => showAnimalSheet(context, d),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            color: Colors.black54,
                            child: Text(
                              s.error ??
                                  '${s.frameMs} ms/frame • ${s.detections.length} objek',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
