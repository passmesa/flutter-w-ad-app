import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:local_app/services/config_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ConfigService _config = ConfigService();
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _config.getAllSettings();
    settings.forEach((key, value) {
      if (!_controllers.containsKey(key)) {
        _controllers[key] = TextEditingController();
      }
      _controllers[key]!.text = value;
    });
    setState(() {});
  }

  Future<void> _saveSettings() async {
    for (var entry in _controllers.entries) {
      await _config.saveSetting(entry.key, entry.value.text);
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings Saved!')));
    }
  }

  Future<void> _pickFile(String key) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result != null) {
      String? path = result.files.single.path;
      if (path != null) {
        setState(() {
          if (!_controllers.containsKey(key)) {
            _controllers[key] = TextEditingController();
          }
          _controllers[key]!.text = path;
        });
      }
    }
  }

  Widget _buildField(String key, String label, {bool isFile = false}) {
    if (!_controllers.containsKey(key)) {
      _controllers[key] = TextEditingController();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controllers[key],
              decoration: InputDecoration(labelText: label),
              obscureText: key == ConfigService.keySmtpPass,
            ),
          ),
          if (isFile)
            IconButton(
              icon: const Icon(Icons.folder_open),
              onPressed: () => _pickFile(key),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Configuration")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            "Active Directory Settings",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          _buildField(
            ConfigService.keyAdServer,
            "AD Server IP (e.g., 192.168.1.1)",
          ),
          _buildField(ConfigService.keyAdPort, "AD Port (default: 389)"),
          _buildField(
            ConfigService.keyAdBaseDn,
            "Base DN (e.g., cn=Users,dc=host,dc=ad,dc=net)",
          ),
          _buildField(
            ConfigService.keyAdBindUser,
            "Bind User (e.g., user@domain.com)",
          ),
          _buildField(ConfigService.keyAdBindPassword, "Bind Password"),
          _buildField(
            ConfigService.keyAdEmailAttribute,
            "Email Attribute (default: mail)",
          ),

          const SizedBox(height: 20),
          const Text(
            "Files",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          _buildField(
            ConfigService.keyCertPath,
            "Signer Cert (.pem)",
            isFile: true,
          ),
          _buildField(
            ConfigService.keyKeyPath,
            "Signer Key (.pem)",
            isFile: true,
          ),
          _buildField(ConfigService.keyWwdrPath, "WWDR (.pem)", isFile: true),
          _buildField(ConfigService.iconPath, "Icon Image Path", isFile: true),

          const SizedBox(height: 20),
          const Text(
            "Pass Details",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          _buildField(
            ConfigService.keyPassTypeId,
            "Pass Type ID (pass.com...)",
          ),
          _buildField(ConfigService.keyTeamId, "Team ID"),
          _buildField(ConfigService.keyOrgName, "Organization Name"),
          _buildField(ConfigService.keyBgColor, "Background Color (rgb)"),
          _buildField(ConfigService.keyFgColor, "Foreground Color (rgb)"),
          _buildField(ConfigService.keyLabelColor, "Label Color (rgb)"),

          const SizedBox(height: 20),
          const Text(
            "SMTP Settings",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          _buildField(ConfigService.keySmtpHost, "Host (e.g., smtp.gmail.com)"),
          _buildField(ConfigService.keySmtpPort, "Port (e.g., 587)"),
          _buildField(ConfigService.keySmtpUser, "Username/Email"),
          _buildField(ConfigService.keySmtpPass, "Password/App Password"),

          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: _saveSettings,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.all(16),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text("Save Configuration"),
          ),
        ],
      ),
    );
  }
}
