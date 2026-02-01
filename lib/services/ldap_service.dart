import 'package:dartdap/dartdap.dart';
import 'package:local_app/models/user_data.dart';
import 'package:local_app/services/config_service.dart';

class LdapService {
  final ConfigService _config = ConfigService();

  /// Connects to Active Directory using SIMPLE authentication
  /// Returns an LDAP connection if successful, null otherwise
  Future<LdapConnection?> connectToAd({
    required String? serverIp,
    required int? port,
    required String? bindUser,
    required String? bindPassword,
  }) async {
    if (serverIp == null || serverIp.isEmpty) {
      throw Exception("AD Server IP not configured");
    }
    if (bindUser == null || bindUser.isEmpty) {
      throw Exception("AD Bind User not configured");
    }
    if (bindPassword == null || bindPassword.isEmpty) {
      throw Exception("AD Bind Password not configured");
    }

    final portNum = port ?? 389;
    print("Start connecting to AD at $serverIp:$portNum...");

    try {
      // Create connection to LDAP server with bind credentials
      final connection = LdapConnection(
        host: serverIp,
        port: portNum,
        ssl: false,
        bindDN: DN(bindUser),
        password: bindPassword,
      );

      // Open connection
      await connection.open();

      // Bind to the server with simple authentication
      await connection.bind();
      print("Binding connection successful");

      return connection;
    } catch (e) {
      print("Error binding to AD: $e");
      return null;
    }
  }

  /// Searches for a user by email in Active Directory
  /// Returns user data if found, null otherwise
  Future<UserData?> searchAdByEmail(
    LdapConnection connection,
    String email, {
    String? baseDn,
    String? emailAttribute,
  }) async {
    try {
      baseDn ??= 'cn=Users,dc=host,dc=ad,dc=net';
      emailAttribute ??= 'mail';

      print("Searching AD for email: $email in $baseDn");

      // Create search filter
      final filter = Filter.equals(emailAttribute, email);

      // Perform the search with WHOLE_SUBTREE scope to search recursively
      final searchResult = await connection.search(DN(baseDn), filter, [
        'givenName',
        'sn',
        'mail',
        'mobile',
        'title',
      ], sizeLimit: 10);

      // Get the first result
      var entry;
      await for (var result in searchResult.stream) {
        entry = result;
        break;
      }

      if (entry == null) {
        print("No results found for email: $email");
        return null;
      }

      final givenName = _getAttributeValue(entry, 'givenName') ?? '';
      final surname = _getAttributeValue(entry, 'sn') ?? '';
      final name = '$givenName $surname'.trim();
      final userEmail = _getAttributeValue(entry, 'mail') ?? email;
      final mobile = _getAttributeValue(entry, 'mobile') ?? '';
      final title = _getAttributeValue(entry, 'title') ?? '';

      print("Found user: $name");

      return UserData(
        name: name,
        email: userEmail,
        title: title,
        mobile: mobile,
      );
    } catch (e) {
      print("Error searching AD: $e");
      return null;
    }
  }

  /// Searches for a user by email using configured AD settings
  /// This is a convenience method that handles connection and searching
  Future<UserData?> findUserByEmail(String email) async {
    final serverIp = await _config.getSetting(ConfigService.keyAdServer);
    final portStr = await _config.getSetting(ConfigService.keyAdPort);
    final bindUser = await _config.getSetting(ConfigService.keyAdBindUser);
    final bindPassword = await _config.getSetting(
      ConfigService.keyAdBindPassword,
    );
    final baseDn = await _config.getSetting(ConfigService.keyAdBaseDn);
    final emailAttribute =
        await _config.getSetting(ConfigService.keyAdEmailAttribute) ?? 'mail';

    final port = portStr != null ? int.tryParse(portStr) : 389;

    final connection = await connectToAd(
      serverIp: serverIp,
      port: port,
      bindUser: bindUser,
      bindPassword: bindPassword,
    );

    if (connection == null) {
      throw Exception("Failed to connect to Active Directory");
    }

    try {
      final user = await searchAdByEmail(
        connection,
        email,
        baseDn: baseDn,
        emailAttribute: emailAttribute,
      );
      return user;
    } finally {
      try {
        await connection.close();
      } catch (e) {
        print("Error closing LDAP connection: $e");
      }
    }
  }

  /// Helper method to safely get attribute values from LDAP result
  static String? _getAttributeValue(SearchEntry entry, String attributeName) {
    try {
      final attribute = entry.attributes[attributeName];
      if (attribute != null && attribute.values.isNotEmpty) {
        // Get the first value from the attribute
        final firstValue = attribute.values.first;
        // ASN1Objects need to be converted to string
        return firstValue.toString();
      }
    } catch (e) {
      print("Error getting attribute $attributeName: $e");
    }
    return null;
  }

  /// Debug method to test connection and list available users
  /// Useful for testing LDAP connectivity and discovering user structure
  Future<void> debugTestConnection({
    required String serverIp,
    required int port,
    required String bindUser,
    required String bindPassword,
    required String baseDn,
  }) async {
    try {
      print("=== LDAP Debug Test ===");
      print("Connecting to $serverIp:$port");
      print("Bind DN: $bindUser");
      print("Base DN: $baseDn");

      final connection = await connectToAd(
        serverIp: serverIp,
        port: port,
        bindUser: bindUser,
        bindPassword: bindPassword,
      );

      if (connection == null) {
        print("❌ Failed to connect");
        return;
      }

      print("✓ Connected successfully");

      // Try to search for all users (wildcard search)
      print("\nSearching for all users with mail attribute...");
      final filter = Filter.present('mail');
      final searchResult = await connection.search(DN(baseDn), filter, [
        'mail',
        'givenName',
        'sn',
        'uid',
        'cn',
      ], sizeLimit: 20);

      int userCount = 0;
      await for (var entry in searchResult.stream) {
        userCount++;
        final mail = _getAttributeValue(entry, 'mail');
        final givenName = _getAttributeValue(entry, 'givenName');
        final surname = _getAttributeValue(entry, 'sn');
        final uid = _getAttributeValue(entry, 'uid');

        print("  User $userCount:");
        print("    DN: ${entry.dn}");
        print("    Email: $mail");
        print("    Name: $givenName $surname");
        print("    UID: $uid");
      }

      print("✓ Found $userCount users");
      await connection.close();
      print("Connection closed");
    } catch (e) {
      print("❌ Error during debug test: $e");
      print("Stack trace: ${StackTrace.current}");
    }
  }
}
