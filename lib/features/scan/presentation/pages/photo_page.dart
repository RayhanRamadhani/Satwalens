import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di.dart';
import '../bloc/photo_cubit.dart';
import '../widgets/animal_sheet.dart';
import '../widgets/box_overlay.dart';

class PhotoPage extends StatelessWidget {
  const PhotoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PhotoCubit(sl(), sl(), sl()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Scan Foto')),
        body: BlocBuilder<PhotoCubit, PhotoState>(
          builder: (context, s) {
            return Column(
              children: [
                Expanded(
                  child: s.loading
                      ? const Center(child: CircularProgressIndicator())
                      : s.imagePath == null
                          ? Center(child: Text(s.message ?? 'Pilih foto hewan'))
                          : Center(
                              child: AspectRatio(
                                aspectRatio: s.imageSize.width / s.imageSize.height,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(File(s.imagePath!), fit: BoxFit.fill),
                                    BoxOverlay(
                                      detections: s.detections,
                                      imageSize: s.imageSize,
                                      onTap: (d) => showAnimalSheet(context, d),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                ),
                if (s.imagePath != null && s.message != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(s.message!),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FilledButton.icon(
                        onPressed: () =>
                            context.read<PhotoCubit>().pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galeri'),
                      ),
                      FilledButton.icon(
                        onPressed: () =>
                            context.read<PhotoCubit>().pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Foto'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
