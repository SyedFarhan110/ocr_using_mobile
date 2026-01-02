import 'package:flutter/material.dart';
import 'dart:async';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/routes.dart';
import '../utils/ocr_storage.dart';

class ScanPage extends StatefulWidget {
  @override
  _ScanPageState createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer textRecognizer = TextRecognizer();
  String recognizedText = '';

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    textRecognizer.close();
    super.dispose();
  }

  Future<void> _read() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);

      if (image != null) {
        final InputImage inputImage = InputImage.fromFilePath(image.path);
        final RecognizedText recognizedTextResult = await textRecognizer
            .processImage(inputImage);

        setState(() {
          recognizedText = recognizedTextResult.text;
        });

        // Save to dashboard
        if (recognizedText.isNotEmpty) {
          await OCRStorage.saveOCRResult(recognizedText, 'camera');
        }

        // Show the recognized text in a dialog or navigate to display it
        if (mounted && recognizedText.isNotEmpty) {
          _showTextDialog(recognizedText);
        }
      }
    } catch (e) {
      setState(() {
        recognizedText = 'Failed to recognize text: $e';
      });
      if (mounted) {
        _showTextDialog(recognizedText);
      }
    }
  }

  void _showTextDialog(String text) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Recognized Text'),
        content: SingleChildScrollView(child: Text(text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void backpressed(BuildContext context) {
    Navigator.pushReplacementNamed(context, MyRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        backpressed(context);
        return false;
      },
      child: Card(
        color: Colors.grey.shade700,
        child: InkWell(
          onTap: () {
            _read();
            // Navigator.pushNamed(context, MyRoutes.scanpage);
            // setState(() {});
          },
          // hoverColor: Colors.orange,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white),
            ),
            height: 40,
            width: 400,
            child: Center(
              child: Text(
                "Scan Using Camera",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
