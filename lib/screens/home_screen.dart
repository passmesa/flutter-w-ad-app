import 'package:flutter/material.dart';
import 'package:local_app/screens/settings_screen.dart';
import 'package:local_app/services/email_service.dart';
import 'package:local_app/services/pass_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _emailController = TextEditingController();
  final EmailService _emailService = EmailService();
  final PassService _passService = PassService();

  bool _loading = false;
  String? _message;
  bool _isError = false;

  void _handleGenerate() async {
    final email = _emailController.text;
    if (email.isEmpty) return;

    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      // 1. Find User from Active Directory
      final user = await _emailService.findUserByEmail(email);
      if (user == null) {
        throw Exception("User not found in Active Directory.");
      }

      // 2. Generate Pass
      final passFile = await _passService.generatePass(user);

      // 3. Send Email
      await _emailService.sendPassEmail(user, passFile);

      setState(() {
        _message = "Pass generated and sent to ${user.email}!";
        _isError = false;
      });
    } catch (e) {
      setState(() {
        _message = "$e";
        _isError = true;
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.grey),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Placeholder for Logo
              const Icon(
                Icons.wallet_membership,
                size: 80,
                color: Colors.deepPurple,
              ),
              const SizedBox(height: 40),

              const Text(
                "Please enter your email address to get your digital business card ✨",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 20),

              if (_message != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _isError ? Colors.red.shade50 : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _isError ? Colors.red : Colors.green,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 20),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _handleGenerate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Get your pass 🚀",
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
