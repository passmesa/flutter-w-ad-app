import 'dart:io';
import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:local_app/models/user_data.dart';
import 'package:local_app/services/config_service.dart';

class EmailService {
  final ConfigService _config = ConfigService();

  // Find user in the CSV file
  Future<UserData?> findUserByEmail(String email) async {
    final csvPath = await _config.getSetting(ConfigService.keyCsvPath);
    if (csvPath == null) throw Exception("CSV path not set.");

    final input = File(csvPath).openRead();
    final fields = await input
        .transform(utf8.decoder)
        .transform(const CsvToListConverter(shouldParseNumbers: false))
        .toList();

    // Assuming row 0 is header
    final headers = fields[0]
        .map((e) => e.toString().toLowerCase().trim())
        .toList();
    final emailIndex = headers.indexOf('email');

    if (emailIndex == -1) throw Exception("CSV must have an 'email' column.");

    final normalizedSearchEmail = email.trim().toLowerCase();
    print(normalizedSearchEmail);
    for (var i = 1; i < fields.length; i++) {
      final row = fields[i];
      if (row.length > emailIndex) {
        final rowEmail = row[emailIndex].toString().trim().toLowerCase();
        if (rowEmail == normalizedSearchEmail) {
          // Found match, map it
          Map<String, dynamic> userMap = {};
          for (var j = 0; j < headers.length; j++) {
            if (j < row.length) {
              userMap[headers[j]] = row[j].toString();
            }
          }
          return UserData.fromMap(userMap);
        }
      }
    }
    return null;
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
