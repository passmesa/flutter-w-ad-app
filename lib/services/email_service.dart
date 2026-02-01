import 'dart:io';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:local_app/models/user_data.dart';
import 'package:local_app/services/config_service.dart';
import 'package:local_app/services/ldap_service.dart';

class EmailService {
  final ConfigService _config = ConfigService();
  final LdapService _ldapService = LdapService();

  // Find user by email from Active Directory
  Future<UserData?> findUserByEmail(String email) async {
    // Fetch user exclusively from Active Directory
    return await _ldapService.findUserByEmail(email);
  }

  Future<void> sendPassEmail(UserData user, File passFile) async {
    final host =
        await _config.getSetting(ConfigService.keySmtpHost) ?? 'smtp.gmail.com';
    final port = int.parse(
      await _config.getSetting(ConfigService.keySmtpPort) ?? '587',
    );
    final username = await _config.getSetting(ConfigService.keySmtpUser);
    final password = await _config.getSetting(ConfigService.keySmtpPass);

    if (username == null || password == null) {
      throw Exception("SMTP credentials missing.");
    }

    final smtpServer = SmtpServer(
      host,
      port: port,
      username: username,
      password: password,
    );

    final message = Message()
      ..from = Address(username, 'Pass Generator App')
      ..recipients.add(user.email.trim())
      ..subject = 'Your Digital Pass'
      ..text = 'Hey,\n\nThis is your digital business card.\n\nRegards,'
      ..attachments.add(FileAttachment(passFile, fileName: 'passport.pkpass'));

    await send(message, smtpServer);
  }
}
