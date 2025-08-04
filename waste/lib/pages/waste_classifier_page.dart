import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class WasteClassifierPage extends StatefulWidget {
  const WasteClassifierPage({super.key});

  @override
  State<WasteClassifierPage> createState() => _WasteClassifierPageState();
}

class _WasteClassifierPageState extends State<WasteClassifierPage> {
  File? _image;
  String _result = '';
  bool _isAnalyzing = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _getImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _result = '';
      });
      _analyzeImage();
    }
  }

  Future<void> _analyzeImage() async {
    if (_image == null) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Replace with your Google Cloud Vision API key
      const apiKey = 'AIzaSyCPuFJeb9QsG2pbte67t5asRD62TMO904o';
      final url = Uri.parse(
          'https://vision.googleapis.com/v1/images:annotate?key=$apiKey');

      // Encode image to base64
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        url,
        body: jsonEncode({
          'requests': [
            {
              'image': {'content': base64Image},
              'features': [
                {'type': 'LABEL_DETECTION', 'maxResults': 5},
              ],
            },
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final labels = data['responses'][0]['labelAnnotations'] as List;
        
        // Simple waste classification logic based on labels
        final wasteType = _classifyWaste(labels.map((l) => l['description'].toString().toLowerCase()).toList());
        
        setState(() {
          _result = 'This appears to be: $wasteType\n\nDetected items:\n${labels.map((l) => '• ${l['description']} (${(double.parse(l['score'].toString()) * 100).toStringAsFixed(1)}%)').join('\n')}';
        });
      } else {
        setState(() {
          _result = 'Error analyzing image';
        });
      }
    } catch (e) {
      setState(() {
        _result = 'Error: $e';
      });
    } finally {
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  String _classifyWaste(List<String> labels) {
    // Add more categories and keywords as needed
    final Map<String, List<String>> wasteCategories = {
      'Plastic': ['plastic', 'bottle', 'container', 'packaging'],
      'Paper': ['paper', 'cardboard', 'newspaper', 'magazine'],
      'Organic': ['food', 'fruit', 'vegetable', 'plant'],
      'Metal': ['metal', 'can', 'aluminum', 'steel'],
      'Glass': ['glass', 'bottle', 'jar'],
      'Electronic': ['electronic', 'device', 'computer', 'phone'],
    };

    for (var label in labels) {
      for (var category in wasteCategories.entries) {
        if (category.value.any((keyword) => label.contains(keyword))) {
          return '${category.key} Waste';
        }
      }
    }

    return 'General Waste';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waste Classifier'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_image != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      _image!,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (_isAnalyzing)
                  const CircularProgressIndicator()
                else if (_result.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _result,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const Text(
                  'Upload or take a photo of waste',
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _getImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Take Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 20),
                    ElevatedButton.icon(
                      onPressed: () => _getImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Upload Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 