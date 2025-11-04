import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SkinDiseasePage extends StatefulWidget {
  const SkinDiseasePage({super.key});

  @override
  State<SkinDiseasePage> createState() => _SkinDiseasePageState();
}

class _SkinDiseasePageState extends State<SkinDiseasePage> {
  // --- State Variables ---
  File? _image;
  final _picker = ImagePicker();
  final _ageController = TextEditingController();
  final _sexController = TextEditingController();
  final _localizationController = TextEditingController();
  bool _isLoading = false; // Now controls the modal overlay
  String _resultText = "";
  Uint8List? _gradCamBytes;
  String _explanationText = "";

  // Theme Colors (use theme later if needed, hardcoding for simplicity now)
  final Color _primaryColor = const Color(0xFF0A4D68);
  final Color _accentColor = const Color(0xFF088395);
  final Color _lightBgColor = Colors.grey.shade100;

  // --- Functions ---
  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _resultText = "";
        _gradCamBytes = null;
        _explanationText = "";
      });
    }
  }

  Future<void> _analyzeImage() async {
    if (_image == null ||
        _ageController.text.isEmpty ||
        _sexController.text.isEmpty ||
        _localizationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image and fill all fields.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _resultText = "";
      _gradCamBytes = null;
      _explanationText = "";
    });

    try {
      final uri = Uri.parse(
        'http://127.0.0.1:8000/api/diagnose/skin',
      ); // Adjust IP
      var request = http.MultipartRequest('POST', uri);
      request.fields['age'] = _ageController.text;
      request.fields['sex'] = _sexController.text;
      request.fields['localization'] = _localizationController.text;
      request.files.add(
        await http.MultipartFile.fromPath('file', _image!.path),
      );
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final disease = responseData['disease'];
        final confidence = responseData['confidence'];
        final gradCamBase64 = responseData['grad_cam_image'];
        final explanation = responseData['explanation_text'];
        Uint8List? decodedBytes;
        if (gradCamBase64 != null &&
            gradCamBase64 != "null" &&
            !gradCamBase64.startsWith("Error")) {
          try {
            decodedBytes = base64Decode(gradCamBase64);
          } catch (e) {
            print("Error decoding base64: $e");
            _resultText =
                "Prediction: $disease\nConfidence: $confidence%\n(Error displaying explanation image)";
          }
        }
        setState(() {
          if (_resultText.isEmpty) {
            _resultText = "Prediction: $disease\nConfidence: $confidence%";
          }
          _gradCamBytes = decodedBytes;
          _explanationText = explanation ?? "No explanation provided.";
        });
      } else {
        /* ... error handling ... */
        setState(() {
          _resultText = "Error: ${response.statusCode}\n${response.body}";
          _explanationText = "";
        });
      }
    } catch (e) {
      /* ... error handling ... */
      setState(() {
        _resultText = "Network Error: Could not connect.";
        _explanationText = "";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _generateAndSavePdfReport() async {
    if (_image == null ||
        _resultText.isEmpty ||
        _gradCamBytes == null ||
        _explanationText.isEmpty ||
        _resultText.startsWith("Error") ||
        _resultText.startsWith("Network")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please successfully analyze an image first.'),
        ),
      );
      return;
    }
    var status = await Permission.storage.request();
    if (!status.isGranted) {
      /* ... permission handling ... */
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Generating PDF report...')));
    final pdf = pw.Document();
    final Uint8List originalImageBytes = await _image!.readAsBytes();
    final imageProvider = pw.MemoryImage(originalImageBytes);
    final gradCamImageProvider = pw.MemoryImage(_gradCamBytes!);

    pdf.addPage(
      /* ... PDF Page definition from previous code ... */
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'MediVision AI - Analysis Report',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                pw.Text(
                  'Date: ${DateTime.now().toLocal().toString().split(' ')[0]}',
                ),
              ],
            ),
          ),
          pw.Divider(thickness: 2),
          pw.SizedBox(height: 20),
          pw.Text(
            'Patient Information:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
          pw.SizedBox(height: 5),
          pw.Text('Age: ${_ageController.text}'),
          pw.Text('Sex: ${_sexController.text}'),
          pw.Text('Lesion Localization: ${_localizationController.text}'),
          pw.SizedBox(height: 20),
          pw.Text(
            'Analysis Results:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
          pw.SizedBox(height: 5),
          pw.Text(_resultText),
          pw.SizedBox(height: 20),
          pw.Text(
            'Images:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Original Image',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: PdfPageFormat.a4.availableWidth / 2.5,
                      child: pw.Image(imageProvider, fit: pw.BoxFit.contain),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Explanation (Grad-CAM)',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: PdfPageFormat.a4.availableWidth / 2.5,
                      child: pw.Image(
                        gradCamImageProvider,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Explanation:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            _explanationText,
            style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
          ),
          pw.SizedBox(height: 30),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.red, width: 1),
              borderRadius: pw.BorderRadius.circular(5),
            ),
            child: pw.Text(
              'Disclaimer: ...',
              style: pw.TextStyle(
                color: PdfColors.red,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
        footer: (pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 1.0 * PdfPageFormat.cm),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount} - Generated by MediVision AI',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey),
          ),
        ),
      ),
    );

    try {
      final String fileName =
          'medivision_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await Printing.sharePdf(bytes: await pdf.save(), filename: fileName);
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF Generated! Choose where to save/share.'),
        ),
      );
    } catch (e) {
      /* ... error handling ... */
    }
  }

  // --- Build Method (UI Overhaul) ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBgColor, // Lighter background
      appBar: AppBar(
        title: const Text("Skin Analysis"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 4.0, // Add shadow
      ),
      body: Stack(
        // Use Stack for loading overlay
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0), // Consistent padding
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Image Section ---
                Card(
                  // Wrap image section in a Card
                  elevation: 2.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        Container(
                          height: 250,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.grey[200],
                          ),
                          child: _image == null
                              ? Center(
                                  child: Icon(
                                    Icons.image_search,
                                    size: 60,
                                    color: Colors.grey.shade400,
                                  ),
                                ) // Placeholder Icon
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(_image!, fit: BoxFit.cover),
                                ),
                        ),
                        const SizedBox(height: 15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            OutlinedButton.icon(
                              // Use OutlinedButton for less emphasis
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text("Gallery"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _accentColor,
                                side: BorderSide(color: _accentColor),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text("Camera"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _accentColor,
                                side: BorderSide(color: _accentColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // --- Metadata Section ---
                Card(
                  // Wrap metadata in a Card
                  elevation: 2.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          "Patient Information",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 15),
                        _buildTextField(
                          _ageController,
                          "Age",
                          Icons.person_outline,
                          TextInputType.number,
                        ),
                        const SizedBox(height: 15),
                        _buildTextField(
                          _sexController,
                          "Sex (e.g., male, female)",
                          Icons.wc_outlined,
                        ),
                        const SizedBox(height: 15),
                        _buildTextField(
                          _localizationController,
                          "Localization (e.g., torso, scalp)",
                          Icons.location_on_outlined,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                // --- Analyze Button ---
                ElevatedButton.icon(
                  // Add icon to main button
                  icon: const Icon(Icons.science_outlined),
                  label: const Text("Analyze Image"),
                  onPressed: _isLoading ? null : _analyzeImage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentColor, // Use accent color
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ), // Rounded corners
                  ),
                ),
                const SizedBox(height: 15),

                // --- Disclaimer ---
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Disclaimer: This tool provides informational AI-based analysis and is not a substitute for professional medical advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
                const SizedBox(height: 10),

                // --- Results Section ---
                if (_resultText.isNotEmpty ||
                    _gradCamBytes != null) // Show card if either result exists
                  Card(
                    elevation: 2.0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    color:
                        _resultText.startsWith("Error") ||
                            _resultText.startsWith("Network")
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Result Text
                          if (_resultText.isNotEmpty)
                            Center(
                              // Center prediction text
                              child: Text(
                                _resultText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      _resultText.startsWith("Error") ||
                                          _resultText.startsWith("Network")
                                      ? Colors.red.shade800
                                      : Colors.green.shade800,
                                ),
                              ),
                            ),

                          // Separator if both text and image exist
                          if (_resultText.isNotEmpty && _gradCamBytes != null)
                            const Divider(height: 30, thickness: 1),

                          // Grad-CAM Image and Explanation
                          if (_gradCamBytes != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Explainability (Grad-CAM):",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  // Clip the explanation image too
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    _gradCamBytes!,
                                    fit: BoxFit.contain,
                                  ), // Use contain to see whole heatmap
                                ),
                                const SizedBox(height: 10),
                                if (_explanationText.isNotEmpty)
                                  Text(
                                    _explanationText,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                const SizedBox(height: 20),
                                Center(
                                  // Center the button
                                  child: ElevatedButton.icon(
                                    onPressed: _generateAndSavePdfReport,
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                    ),
                                    label: const Text("Save Report as PDF"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.indigoAccent,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // --- NEW: Loading Overlay ---
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(
                  0.5,
                ), // Semi-transparent overlay
                child: const Center(
                  child: Column(
                    // Show text with spinner
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 15),
                      Text(
                        "Analyzing...",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- Helper for TextFields ---
  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, [
    TextInputType? keyboardType,
  ]) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _accentColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: _primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.none,
    );
  }

  // --- Dispose Method ---
  @override
  void dispose() {
    _ageController.dispose();
    _sexController.dispose();
    _localizationController.dispose();
    super.dispose();
  }
}
