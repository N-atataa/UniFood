import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_service.dart';

class MediaService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserService _userService = UserService();

  static const int maxImageSizeBytes = 200 * 1024;

  // ==========================================
  // VENDOR ACCESS VALIDATION
  // ==========================================

  Future<String> _requireVendorAccess() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    if (!await _userService.canAccessVendorFeatures()) {
      throw StateError('An approved and active vendor account is required.');
    }

    if (_auth.currentUser?.uid != uid) {
      throw StateError('Authentication state has changed.');
    }

    return uid;
  }

  // ==========================================
  // IMAGE VALIDATION
  // ==========================================

  String _validateImage(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('An image is required.');
    }

    if (bytes.length > maxImageSizeBytes) {
      throw ArgumentError('Image size must not exceed 200 KiB.');
    }

    const pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

    bool isPng = bytes.length >= pngSignature.length;

    if (isPng) {
      for (int i = 0; i < pngSignature.length; i++) {
        if (bytes[i] != pngSignature[i]) {
          isPng = false;
          break;
        }
      }
    }

    if (isPng) {
      return 'image/png';
    }

    final isJpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;

    if (isJpeg) {
      return 'image/jpeg';
    }

    throw ArgumentError('Only PNG and JPEG images are supported.');
  }

  // ==========================================
  // SHARED IMAGE STORAGE
  // ==========================================

  Future<String> _saveMedia({
    required DocumentReference<Map<String, dynamic>> parentRef,
    required String mediaId,
    required String pathField,
    required Uint8List bytes,
    required String vendorId,
  }) async {
    final imageBytes = Uint8List.fromList(bytes);
    final contentType = _validateImage(imageBytes);

    if (_auth.currentUser?.uid != vendorId) {
      throw StateError('Authentication state has changed.');
    }

    final mediaRef = parentRef.collection('media').doc(mediaId);

    final batch = _firestore.batch();

    // Create or replace the image document.
    batch.set(mediaRef, {
      'image_bytes': Blob(imageBytes),
      'content_type': contentType,
      'updated_at': FieldValue.serverTimestamp(),
    });

    // Update the corresponding outlet or menu image path.
    batch.update(parentRef, {
      pathField: mediaRef.path,
      'updated_at': FieldValue.serverTimestamp(),
    });

    // Both changes must succeed together.
    await batch.commit();

    return mediaRef.path;
  }

  // ==========================================
  // OUTLET IMAGE UPLOAD AND REPLACEMENT
  // ==========================================

  Future<String> uploadOutletImage(Uint8List bytes) async {
    final vendorId = await _requireVendorAccess();

    return _saveMedia(
      parentRef: _firestore.collection('outlets').doc(vendorId),
      mediaId: 'image',
      pathField: 'image_path',
      bytes: bytes,
      vendorId: vendorId,
    );
  }

  // ==========================================
  // PAYMENT QR UPLOAD AND REPLACEMENT
  // ==========================================

  Future<String> uploadPaymentQr(Uint8List bytes) async {
    final vendorId = await _requireVendorAccess();

    return _saveMedia(
      parentRef: _firestore.collection('outlets').doc(vendorId),
      mediaId: 'payment_qr',
      pathField: 'payment_qr_path',
      bytes: bytes,
      vendorId: vendorId,
    );
  }

  // ==========================================
  // MENU IMAGE UPLOAD AND REPLACEMENT
  // ==========================================

  Future<String> uploadMenuItemImage({
    required String menuItemId,
    required Uint8List bytes,
  }) async {
    final vendorId = await _requireVendorAccess();

    final menuRef = _firestore.collection('menu_items').doc(menuItemId);

    final snapshot = await menuRef.get(const GetOptions(source: Source.server));

    final menu = snapshot.data();

    if (!snapshot.exists || menu == null) {
      throw StateError('Menu item does not exist.');
    }

    if (menu['outlet_ID'] != vendorId) {
      throw StateError('You cannot manage another outlet\'s menu images.');
    }

    return _saveMedia(
      parentRef: menuRef,
      mediaId: 'image',
      pathField: 'image_path',
      bytes: bytes,
      vendorId: vendorId,
    );
  }

  // ==========================================
  // MEDIA PATH VALIDATION
  // ==========================================

  bool isSupportedMediaPath(String path) {
    final parts = path.split('/');

    if (parts.length != 4 || parts[1].isEmpty || parts[2] != 'media') {
      return false;
    }

    if (parts[0] == 'outlets') {
      return ['image', 'payment_qr'].contains(parts[3]);
    }

    if (parts[0] == 'menu_items') {
      return parts[3] == 'image';
    }

    return false;
  }

  // ==========================================
  // IMAGE DATA CONVERSION
  // ==========================================

  Uint8List? _extractImageBytes(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();

    if (!snapshot.exists || data == null) {
      return null;
    }

    final image = data['image_bytes'];

    if (image is! Blob) {
      throw StateError('Invalid stored image data.');
    }

    return image.bytes;
  }

  // ==========================================
  // IMAGE RETRIEVAL
  // ==========================================

  Future<Uint8List?> getImageBytes(String imagePath) async {
    if (!isSupportedMediaPath(imagePath)) {
      return null;
    }

    final snapshot = await _firestore
        .doc(imagePath)
        .get(const GetOptions(source: Source.server));

    return _extractImageBytes(snapshot);
  }

  // ==========================================
  // REAL-TIME IMAGE MONITORING
  // ==========================================

  Stream<Uint8List?> watchImageBytes(String imagePath) {
    if (!isSupportedMediaPath(imagePath)) {
      return Stream<Uint8List?>.value(null);
    }

    return _firestore.doc(imagePath).snapshots().map(_extractImageBytes);
  }
}
