import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../utils/ocr_storage.dart';

class RealtimeOCRPage extends StatefulWidget {
  const RealtimeOCRPage({Key? key}) : super(key: key);

  @override
  _RealtimeOCRPageState createState() => _RealtimeOCRPageState();
}

class _RealtimeOCRPageState extends State<RealtimeOCRPage> {
  CameraController? _cameraController;
  final TextRecognizer _textRecognizer = TextRecognizer();
  bool _isProcessing = false;
  List<String> _recognizedTexts = [];
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  Timer? _captureTimer;
  final ScrollController _scrollController = ScrollController();
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _recognizedTexts.add('No cameras available');
        });
        return;
      }

      _cameraController = CameraController(
        _cameras![0],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      if (!mounted) return;

      setState(() {
        _isInitialized = true;
      });

      // Start continuous capture
      _startContinuousCapture();
    } catch (e) {
      setState(() {
        _recognizedTexts.add('Camera initialization error: $e');
      });
    }
  }

  void _startContinuousCapture() {
    if (!_isScanning) {
      setState(() {
        _isScanning = true;
      });

      _captureTimer = Timer.periodic(const Duration(milliseconds: 1500), (
        timer,
      ) async {
        if (!_isProcessing && _isScanning && mounted) {
          await _captureAndProcessImage();
        }
      });
    }
  }

  void _stopContinuousCapture() {
    setState(() {
      _isScanning = false;
    });
    _captureTimer?.cancel();
  }

  Future<void> _captureAndProcessImage() async {
    if (_isProcessing || !_isInitialized) return;

    _isProcessing = true;

    try {
      final image = await _cameraController!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);

      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      if (mounted && recognizedText.text.isNotEmpty) {
        setState(() {
          _recognizedTexts.insert(0, recognizedText.text);

          // Auto-save to storage
          OCRStorage.saveOCRResult(recognizedText.text, 'realtime');
        });

        // Auto scroll to top
        Future.delayed(Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      print('Error processing image: $e');
    } finally {
      _isProcessing = false;
    }
  }

  void _clearTexts() {
    setState(() {
      _recognizedTexts.clear();
    });
  }

  void _toggleScanning() {
    if (_isScanning) {
      _stopContinuousCapture();
    } else {
      _startContinuousCapture();
    }
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    _scrollController.dispose();
    _cameraController?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Real-time OCR Scanner",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
        ),
        backgroundColor: Colors.grey.shade100,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: Icon(_isScanning ? Icons.pause : Icons.play_arrow),
            onPressed: _toggleScanning,
            tooltip: _isScanning ? 'Pause Scanning' : 'Start Scanning',
          ),
          IconButton(
            icon: Icon(Icons.clear_all),
            onPressed: _clearTexts,
            tooltip: 'Clear Text',
          ),
        ],
      ),
      body: _isInitialized
          ? Column(
              children: [
                Expanded(
                  flex: 2,
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        child: CameraPreview(_cameraController!),
                      ),
                      if (_isProcessing)
                        Positioned(
                          top: 16,
                          right: 16,
                          child: Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Processing...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 16,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _isScanning ? Colors.green : Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _isScanning ? 'SCANNING' : 'PAUSED',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    color: Colors.grey.shade600,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Extracted Text Dashboard',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_recognizedTexts.length} frames',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _recognizedTexts.isEmpty
                              ? Center(
                                  child: Text(
                                    'Point camera at text to start scanning...',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 16,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  controller: _scrollController,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  itemCount: _recognizedTexts.length,
                                  itemBuilder: (context, index) {
                                    return Card(
                                      color: Colors.grey.shade700,
                                      margin: EdgeInsets.only(bottom: 12),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                // Text(
                                                //   'Frame ${index + 1}',
                                                //   style: TextStyle(
                                                //     color: Colors.white70,
                                                //     fontSize: 12,
                                                //     fontWeight: FontWeight.bold,
                                                //   ),
                                                // ),
                                                Icon(
                                                  Icons.text_fields,
                                                  color: Colors.green,
                                                  size: 16,
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 8),
                                            SelectableText(
                                              _recognizedTexts[index],
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  Text(
                    _recognizedTexts.isEmpty
                        ? 'Initializing camera...'
                        : _recognizedTexts.last,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: Container(
        width: double.infinity,
        height: 10,
        color: Colors.grey.shade800,
      ),
    );
  }
}
