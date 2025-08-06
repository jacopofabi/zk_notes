import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:zk_notes/pages/notes_page.dart';
import 'package:zk_notes/services/secure_storage.dart';
import 'package:zk_notes/services/vault_crypto.dart';
import 'package:lottie/lottie.dart';


class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _controller = TextEditingController();
  bool _vaultExists = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _checkInitialState();
  }

  Future<void> _checkInitialState() async {
    final path = await VaultCrypto.getVaultPath();
    final fileExists = await File(path).exists();

    setState(() {
      _vaultExists = fileExists;
    });
  }

  // Method to handle password login
  Future<void> _handleLogin() async {
    _showLoading();
    try {
      final data = await VaultCrypto.loadAndDecryptVault(password: _controller.text);
      if (!mounted) return;
      Navigator.of(context).pop(); // rimuovi loading

      // Salva la password nel SecureStorage
      //await SecureStorage.saveMasterPassword(_controller.text);
      _navigateToNotesPage(data);

    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop(); // rimuovi loading
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('Errore'),
          content: Text('Password errata o vault corrotto'),
        ),
      );
    }
  }

  // Create Vault for the first time
  Future<void> _setupVault() async {
    if (_controller.text.isEmpty) return;
    _showLoading();
    const emptyVaultJson = '{"notes":[]}';
    try {
      await VaultCrypto.encryptAndSaveVault(
        plainText: emptyVaultJson,
        password: _controller.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(); // rimuovi loading

      // Salva la password nel SecureStorage
      await SecureStorage.setMasterPassword(_controller.text);
      // Salva il timeout di default nel SecureStorage
      await SecureStorage.setSessionTimeout(60);
      _navigateToNotesPage(emptyVaultJson);

    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop(); // rimuovi loading
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('Errore'),
          content: Text('Errore durante la creazione del vault'),
        ),
      );
    }
  }

  // Show dialog to notify the wait of the Vault's creation process
  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: SizedBox(
          height: 100,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text("Caricamento..."),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToNotesPage(String vaultJson) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, secondaryAnimation) => NotesPage(
          vaultJson: vaultJson
        ),
        transitionsBuilder: (_, animation, _, child) {
          final offsetAnimation = Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          ));

          final fadeAnimation = Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          ));

          return SlideTransition(
            position: offsetAnimation,
            child: FadeTransition(
              opacity: fadeAnimation,
              child: child,
            ),
          );
        },
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'ZK Notes', 
          style: const TextStyle(color: Colors.black),
        ),
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // SFONDO SFUMATO
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFe0c3fc), Color(0xFF8ec5fc)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // CONTENUTO CON ANIMAZIONI
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const Spacer(),

                  // ANIMAZIONE LOTTIE
                  Lottie.asset(
                    'assets/locker.json',
                    height: 140,
                    repeat: true,
                  ),

                  // DESCRIZIONE DELL'APP
                  const Text(
                    'ZK Notes è un’app di note zero-knowledge, progettata\n'
                    'per proteggere i tuoi dati sensibili in modo sicuro\n'
                    'e completamente offline.\n\n',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // GLASS CONTAINER
                  AnimatedOpacity(
                    opacity: 1,
                    duration: const Duration(milliseconds: 800),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.black.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: _controller,
                                obscureText: _obscurePassword,
                                style: const TextStyle(color: Colors.black),
                                decoration: InputDecoration(
                                  labelText: _vaultExists ? 'Inserisci password' : 'Scegli una nuova password',
                                  labelStyle: const TextStyle(color: Colors.black),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  filled: true,
                                  fillColor: Colors.black.withValues(alpha: 0.1),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword ? Icons.visibility : Icons.visibility_off,
                                      color: Colors.black,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),
                              ),

                              if (!_vaultExists) ...[
                                const SizedBox(height: 8),
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'La password deve avere minimo 10 caratteri e deve contenere:\n• almeno una lettera maiuscola\n• almeno una lettera minuscola\n• almeno un carattere speciale\n• almeno un numero',
                                    style: TextStyle(fontSize: 12, color: Colors.black),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 24),

                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  backgroundColor: Colors.deepPurple,
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                ),
                                onPressed: _vaultExists ? _handleLogin : _setupVault,
                                child: Text(
                                  _vaultExists ? 'Accedi' : 'Crea vault',
                                  style: TextStyle(color: Colors.black.withValues(alpha: 0.8)),
                                ),
                              ),

                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}