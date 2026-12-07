import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

enum PdfPagePreset { a4, letter, fit }

enum PdfMarginPreset { none, standard, wide }

class PdfToolsController extends GetxController {
  final ImagePicker _picker = ImagePicker();

  final RxInt activeMode = 0.obs; // 0: Photos to PDF, 1: Text to PDF
  final RxList<File> images = <File>[].obs;
  final Rx<PdfPagePreset> pagePreset = PdfPagePreset.a4.obs;
  final Rx<PdfMarginPreset> marginPreset = PdfMarginPreset.standard.obs;
  final RxBool includePageNumbers = true.obs;
  final RxString customTitle = ''.obs;
  final RxString textBody = ''.obs;

  final RxBool isWorking = false.obs;
  final RxString lastPdfPath = ''.obs;
  final RxList<File> savedPdfs = <File>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadSavedPdfs();
  }

  Future<Directory> _outDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'pdf_tools'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> loadSavedPdfs() async {
    try {
      final dir = await _outDir();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.pdf'))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      savedPdfs.assignAll(files);
    } catch (_) {}
  }

  Future<void> pickImages() async {
    try {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty) return;
      images.addAll(picked.map((x) => File(x.path)));
      lastPdfPath.value = '';
    } catch (e) {
      Get.snackbar('PDF Studio', 'Could not pick images: $e');
    }
  }

  Future<void> captureImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera);
      if (picked == null) return;
      images.add(File(picked.path));
      lastPdfPath.value = '';
    } catch (e) {
      Get.snackbar('PDF Studio', 'Could not capture photo: $e');
    }
  }

  void moveImageLeft(int index) {
    if (index <= 0 || index >= images.length) return;
    final item = images.removeAt(index);
    images.insert(index - 1, item);
  }

  void moveImageRight(int index) {
    if (index < 0 || index >= images.length - 1) return;
    final item = images.removeAt(index);
    images.insert(index + 1, item);
  }

  void removeImage(int index) {
    if (index < 0 || index >= images.length) return;
    images.removeAt(index);
  }

  void clearImages() {
    images.clear();
    lastPdfPath.value = '';
  }

  double get _marginPoints => switch (marginPreset.value) {
        PdfMarginPreset.none => 0,
        PdfMarginPreset.standard => 24,
        PdfMarginPreset.wide => 44,
      };

  PdfPageFormat? get _resolvedFormat => switch (pagePreset.value) {
        PdfPagePreset.a4 => PdfPageFormat.a4,
        PdfPagePreset.letter => PdfPageFormat.letter,
        PdfPagePreset.fit => null,
      };

  String _safeFileName(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'[^\w\- ]'), '');
    final slug = trimmed.replaceAll(RegExp(r'\s+'), '_');
    if (slug.isEmpty) {
      return 'toolmate_${DateTime.now().millisecondsSinceEpoch}.pdf';
    }
    return '${slug}_${DateTime.now().millisecondsSinceEpoch % 10000}.pdf';
  }

  Future<File?> buildPdf() async {
    if (activeMode.value == 0 && images.isEmpty) {
      Get.snackbar('PDF Studio', 'Pick at least one image');
      return null;
    }
    if (activeMode.value == 1 && textBody.value.trim().isEmpty) {
      Get.snackbar('PDF Studio', 'Enter some text for your PDF document');
      return null;
    }

    isWorking.value = true;
    try {
      final doc = pw.Document(
        title: customTitle.value.trim().isEmpty
            ? 'Toolmate Document'
            : customTitle.value.trim(),
        creator: 'Toolmate PDF Studio',
      );

      if (activeMode.value == 0) {
        final margin = _marginPoints;
        final total = images.length;
        for (var i = 0; i < total; i++) {
          final bytes = await images[i].readAsBytes();
          final image = pw.MemoryImage(bytes);
          final format = _resolvedFormat ??
              PdfPageFormat(
                image.width?.toDouble() ?? PdfPageFormat.a4.width,
                image.height?.toDouble() ?? PdfPageFormat.a4.height,
                marginAll: margin,
              );
          doc.addPage(
            pw.Page(
              pageFormat: format,
              margin: pw.EdgeInsets.all(margin),
              build: (ctx) => pw.Column(
                children: [
                  pw.Expanded(
                    child: pw.Center(
                      child: pw.Image(image, fit: pw.BoxFit.contain),
                    ),
                  ),
                  if (includePageNumbers.value)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 6),
                      child: pw.Text(
                        'Page ${i + 1} of $total',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
      } else {
        final title = customTitle.value.trim();
        final paragraphs = textBody.value
            .split('\n')
            .map((e) => e.trimRight())
            .toList();
        final format = _resolvedFormat ?? PdfPageFormat.a4;

        doc.addPage(
          pw.MultiPage(
            pageFormat: format,
            margin: pw.EdgeInsets.all(_marginPoints == 0 ? 28 : _marginPoints),
            header: (ctx) => title.isEmpty
                ? pw.SizedBox()
                : pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 10),
                    child: pw.Text(
                      title,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ),
            footer: (ctx) => includePageNumbers.value
                ? pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                  )
                : pw.SizedBox(),
            build: (ctx) => [
              for (final line in paragraphs)
                if (line.trim().isEmpty)
                  pw.SizedBox(height: 8)
                else
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 6),
                    child: pw.Text(
                      line,
                      style: const pw.TextStyle(fontSize: 12, lineSpacing: 4),
                    ),
                  ),
            ],
          ),
        );
      }

      final outDir = await _outDir();
      final outFile = File(p.join(outDir.path, _safeFileName(customTitle.value)));
      await outFile.writeAsBytes(await doc.save(), flush: true);
      lastPdfPath.value = outFile.path;
      await loadSavedPdfs();
      Get.snackbar('PDF Studio', 'PDF saved successfully');
      return outFile;
    } catch (e) {
      Get.snackbar('PDF Studio', 'PDF build failed: $e');
      return null;
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> buildAndShare() async {
    final file = await buildPdf();
    if (file == null) return;
    await sharePdf(file);
  }

  Future<void> sharePdf(File file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Document created with Toolmate PDF Studio',
      ),
    );
  }

  Future<void> deleteSavedPdf(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
      if (lastPdfPath.value == file.path) {
        lastPdfPath.value = '';
      }
      await loadSavedPdfs();
    } catch (e) {
      Get.snackbar('PDF Studio', 'Delete failed: $e');
    }
  }

  String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
