import 'package:flutter/material.dart';
import 'package:zk_notes/pages/auth_page.dart';
import 'package:zk_notes/services/auto_logout_mixin.dart';
import 'package:zk_notes/services/secure_storage.dart';
import 'package:zk_notes/services/vault_crypto.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with WidgetsBindingObserver, AutoLogoutMixin {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  int _selectedTimeoutSeconds = 60; // default 1 minuto
  final List<int> _timeoutOptions = [30, 60, 120, 180, 240, 300, 360, 420, 480, 540, 600];

  @override
  void initState() {
    super.initState();
    _loadTimeout();
  }

  Future<void> _loadTimeout() async {
    final timeout = await SecureStorage.getSessionTimeout();
    setState(() {
      _selectedTimeoutSeconds = timeout;
    });
  }

  Future<void> _saveTimeout(int seconds) async {
    await SecureStorage.setSessionTimeout(seconds);
    setState(() {
      _selectedTimeoutSeconds = seconds;
    });
  }

  Future<void> _handleChangePassword() async {
    final oldPass = _oldPasswordController.text;
    final newPass = _newPasswordController.text;
    final currentPass = await SecureStorage.getMasterPassword();

    if (oldPass.isEmpty || newPass.isEmpty) {
      _showMessage('Compila entrambi i campi.');
      return;
    }
    if (oldPass != currentPass) {
      _showMessage('La vecchia password non è corretta!');
      return;
    }
    if (SecureStorage.isPasswordValid(newPass)) {
      _showMessage('Il formato della nuova password non è accettabile!');
      return;
    }

    try {
      final vaultJson = await VaultCrypto.loadAndDecryptVault(password: oldPass);

      await VaultCrypto.encryptAndSaveVault(
        plainText: vaultJson,
        password: newPass,
      );

      await SecureStorage.setMasterPassword(newPass);
      _showMessage('Password cambiata con successo');
    } catch (e) {
      _showMessage('Errore nel cambio password: $e');
    }
  }

  Future<void> _handleLogout() async {
    await SecureStorage.clearAll();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (route) => false,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Impostazioni')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // Cambio password
            const Text(
              'Cambio password:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _oldPasswordController,
              decoration: const InputDecoration(
                labelText: 'Vecchia password',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPasswordController,
              decoration: const InputDecoration(
                labelText: 'Nuova password',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 8),
            const Text(
              'La nuova password deve avere minimo 10 caratteri e deve contenere:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.only(left: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• Almeno una lettera maiuscola', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text('• Almeno una lettera minuscola', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text('• Almeno un carattere speciale', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text('• Almeno un numero', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _handleChangePassword,
              child: const Text('Cambia password'),
            ),

            const Divider(height: 40),

            // Timeout automatico
            const Text(
              'Timeout di logout automatico:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _selectedTimeoutSeconds,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: _timeoutOptions.map((value) {
                final label = value < 60
                    ? '$value secondi'
                    : '${value ~/ 60} minut${value == 60 ? 'o' : 'i'}';
                return DropdownMenuItem(
                  value: value,
                  child: Text(label),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedTimeoutSeconds = value;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                await _saveTimeout(_selectedTimeoutSeconds);
                _showMessage('Timeout aggiornato con successo');
              },
              child: const Text('Modifica timeout'),
            ),

            const Divider(height: 40),

            //const SizedBox(height: 24),
            
            // Logout manuale
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: _handleLogout,
              child: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}
