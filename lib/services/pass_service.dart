import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
// import 'dart:ui'; // REMOVED: Caused type conflict with passkit's Color
import 'package:passkit/passkit.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:local_app/models/user_data.dart';
import 'package:local_app/services/config_service.dart';

class PassService {
  final ConfigService _config = ConfigService();

  /// Creates a minimal 1x1 pixel white PNG image as a fallback icon
  /// This is required for iOS/Apple Wallet to work properly
  Uint8List _createDefaultIcon() {
    // Minimal 1x1 white PNG (base64 decoded)
    // PNG header + 1x1 white pixel + checksum
    return Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
      0x00, 0x00, 0x00, 0x0D, // IHDR chunk length
      0x49, 0x48, 0x44, 0x52, // IHDR
      0x00, 0x00, 0x00, 0x01, // width: 1
      0x00, 0x00, 0x00, 0x01, // height: 1
      0x08, 0x02, 0x00, 0x00, 0x00, // bit depth, color type, etc.
      0x90, 0x77, 0x53, 0xDE, // CRC
      0x00, 0x00, 0x00, 0x0C, // IDAT chunk length
      0x49, 0x44, 0x41, 0x54, // IDAT
      0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00, 0x00, 0x00, 0x03, 0x00, 0x01,
      0x6C, 0xF6, 0x89, 0x06, // CRC
      0x00, 0x00, 0x00, 0x00, // IEND chunk length
      0x49, 0x45, 0x4E, 0x44, // IEND
      0xAE, 0x42, 0x60, 0x82, // CRC
    ]);
  }

  Future<File> generatePass(UserData user) async {
    // 1. Load Configuration
    final passTypeId =
        await _config.getSetting(ConfigService.keyPassTypeId) ?? '';
    final teamId = await _config.getSetting(ConfigService.keyTeamId) ?? '';
    final orgName = await _config.getSetting(ConfigService.keyOrgName) ?? '';

    // Load color strings
    final bgColorStr = await _config.getSetting(ConfigService.keyBgColor);
    final fgColorStr = await _config.getSetting(ConfigService.keyFgColor);
    final labelColorStr = await _config.getSetting(ConfigService.keyLabelColor);

    final certPath = await _config.getSetting(ConfigService.keyCertPath);
    final keyPath = await _config.getSetting(ConfigService.keyKeyPath);
    final iconPath = await _config.getSetting(ConfigService.iconPath);

    if (certPath == null || keyPath == null) {
      throw Exception("Certificate paths are not configured in Settings.");
    }

    // 2. Read Certificate Files
    final certContent = await File(certPath).readAsString();
    final keyContent = await File(keyPath).readAsString();
    // final wwdrContent = await File(wwdrPath).readAsString(); // Removed based on signature

    // 3. Create Barcode Content (VCARD)
    final vCard =
        "BEGIN:VCARD\r\n"
        "VERSION:3.0\r\n"
        "N:${user.name}\r\n"
        "TITLE:${user.title}\n"
        "ORG:$orgName\r\n"
        "URL:${user.website}\r\n"
        "EMAIL;TYPE=INTERNET:${user.email}\r\n"
        "TEL;TYPE=voice,cell,pref:${user.mobile}\r\n"
        "END:VCARD\r\n";

    // 4. Create PassData (New Structure)
    final passData = PassData(
      passTypeIdentifier: passTypeId,
      teamIdentifier: teamId,
      organizationName: orgName,
      serialNumber: const Uuid().v4(),
      description: "Digital Business Card",
      formatVersion: 1,
      backgroundColor: parseColor(bgColorStr),
      foregroundColor: parseColor(fgColorStr),
      labelColor: parseColor(labelColorStr),
      barcodes: [
        Barcode(
          format: PkPassBarcodeType.qr,
          message: vCard,
          messageEncoding: 'iso-8859-1',
        ),
      ],
      generic: PassStructure(
        primaryFields: [FieldDict(key: 'member', value: user.name, label: '')],
        secondaryFields: [
          FieldDict(key: 'subtitle', value: user.title, label: 'Title'),
        ],
        auxiliaryFields: [
          FieldDict(key: 'level', value: user.email, label: 'Email'),
          FieldDict(
            key: 'favorite',
            value: user.mobile,
            label: 'Mobile',
            textAlignment: PkTextAlignment.right,
          ),
        ],
      ),
    );

    // 5. Create PkPass Object (New Structure)
    // Load icon image - use provided path or create a minimal default icon
    // iOS/Apple Wallet requires at least one image to work properly
    Uint8List iconBytes;
    if (iconPath != null && iconPath.isNotEmpty) {
      try {
        iconBytes = await File(iconPath).readAsBytes();
        print("Generating pass with provided icon");
      } catch (e) {
        print("Failed to read icon file: $e. Using default icon.");
        iconBytes = _createDefaultIcon();
      }
    } else {
      print("Generating pass with default icon (no path provided)");
      iconBytes = _createDefaultIcon();
    }

    final PkImage iconImage = PkImage(image1: iconBytes);

    final pkPass = PkPass(pass: passData, icon: iconImage, logo: iconImage);

    // 6. Sign and Write
    // Uses the fixed signature: write({required String? certificatePem, required String? privateKeyPem, X509? overrideWwdrCert})
    final passBytes = pkPass.write(
      certificatePem: certContent,
      privateKeyPem: keyContent,
    );

    if (passBytes == null) {
      throw Exception("Failed to generate pass bytes.");
    }

    // 7. Save to Temporary File
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/passport_${user.email}.pkpass');
    await file.writeAsBytes(passBytes);

    return file;
  }
}
