import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  // LDAP / Active Directory Settings
  static const String keyAdServer = 'ad_server';
  static const String keyAdPort = 'ad_port';
  static const String keyAdBaseDn = 'ad_base_dn';
  static const String keyAdBindUser = 'ad_bind_user';
  static const String keyAdBindPassword = 'ad_bind_password';

  // Email attribute to search for users (default: mail)
  static const String keyAdEmailAttribute = 'ad_email_attribute';

  static const String keySmtpHost = 'smtp_host';
  static const String keySmtpPort = 'smtp_port';
  static const String keySmtpUser = 'smtp_user';
  static const String keySmtpPass = 'smtp_pass';
  static const String keyCertPath = 'cert_path'; // signerCert.pem
  static const String keyKeyPath = 'key_path'; // signerKey.pem
  static const String keyWwdrPath = 'wwdr_path'; // WWDR.pem
  static const String keyPassTypeId = 'pass_type_id';
  static const String keyTeamId = 'team_id';
  static const String keyOrgName = 'org_name';
  static const String keyBgColor = 'bg_color';
  static const String keyFgColor = 'fg_color';
  static const String keyLabelColor = 'label_color';
  static const String iconPath = 'icon_path';

  Future<void> saveSetting(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<String?> getSetting(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<Map<String, String>> getAllSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final Map<String, String> settings = {};
    for (String key in keys) {
      settings[key] = prefs.get(key).toString();
    }
    return settings;
  }
}
