import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../secrets.dart';

/// A user-facing image-upload error (already formatted for display).
class ImageUploadException implements Exception {
  final String message;
  ImageUploadException(this.message);
  @override
  String toString() => message;
}

/// Uploads images to ImgBB (https://imgbb.com) and returns the hosted URL.
class ImageUploadService {
  ImageUploadService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// ImgBB hard limit is 32 MB per upload.
  static const int maxBytes = 32 * 1024 * 1024;

  /// Uploads [bytes] and returns `data.display_url`. Throws
  /// [ImageUploadException] with a readable message on any failure.
  Future<String> uploadImage(Uint8List bytes, {String? filename}) async {
    if (imgbbApiKey.isEmpty || imgbbApiKey == 'YOUR_IMGBB_API_KEY') {
      throw ImageUploadException('ImgBB API key is not set — add it to lib/secrets.dart.');
    }
    if (bytes.isEmpty) {
      throw ImageUploadException('The selected file is empty.');
    }
    if (bytes.length > maxBytes) {
      throw ImageUploadException('Image is too large (max 32 MB).');
    }

    final uri = Uri.parse('https://api.imgbb.com/1/upload');

    http.Response response;
    try {
      final request = http.MultipartRequest('POST', uri)
        // Sent as a field (not a query param) so the key doesn't land in logs.
        ..fields['key'] = imgbbApiKey
        ..files.add(http.MultipartFile.fromBytes('image', bytes, filename: filename ?? 'upload.png'));
      final streamed = await _client.send(request).timeout(const Duration(seconds: 60));
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ImageUploadException('Network error while uploading — check your connection.');
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ImageUploadException('Invalid response from ImgBB (HTTP ${response.statusCode}).');
    }

    if (response.statusCode != 200 || json['success'] != true) {
      final error = json['error'];
      final rawMessage = error is Map ? error['message'] : null;
      throw ImageUploadException(
          rawMessage is String ? rawMessage : 'ImgBB rejected the upload (HTTP ${response.statusCode}).');
    }

    final data = json['data'];
    final url = data is Map ? data['display_url'] : null;
    if (url is! String || url.isEmpty) {
      throw ImageUploadException('ImgBB response did not contain an image URL.');
    }
    return url;
  }

  /// Releases the underlying HTTP client. Call from the owner's dispose().
  void close() => _client.close();
}
