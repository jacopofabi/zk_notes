import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:zk_notes/models/note.dart';
import 'package:zk_notes/pages/edit_page.dart';
import 'package:zk_notes/pages/settings_page.dart';
import 'package:zk_notes/services/auto_logout_mixin.dart';
import 'package:zk_notes/services/vault_crypto.dart';
import 'package:zk_notes/services/secure_storage.dart';

class NotesPage extends StatefulWidget {
  final String vaultJson;

  const NotesPage({
    super.key,
    required this.vaultJson
  });

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> with WidgetsBindingObserver, AutoLogoutMixin {
  List<Note> notes = [];
  int _nextId = 0;

  Timer? _logoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadNotesFromVaultJson();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _logoutTimer?.cancel();
    super.dispose();
  }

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
                Text("Salvataggio..."),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _showExportInfoDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Informazioni sull’export"),
        content: const Text(
          "L’export per il backup salva sul device il vault cifrato delle note, che può essere decriptato "
          "SOLO tramite la master password utilizzata nell’app.\n\n"
          "Per questioni di sicurezza, quindi, l’export avviene in locale. "
          "Puoi successivamente salvare il backup dove preferisci (HDD, cloud, ecc.).",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Annulla"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Procedi con l’export"),
          ),
        ],
      ),
    ) ?? false;
  }

  void _loadNotesFromVaultJson() {
    final decoded = json.decode(widget.vaultJson);
    final notesFromVault = decoded['notes'] as List<dynamic>? ?? [];
    notes = notesFromVault.map((n) => Note.fromJson(n)).toList();
    _nextId = notes.isEmpty ? 1 : (notes.map((n) => n.id).reduce((a, b) => a > b ? a : b) + 1);
  }

  Future<void> _saveNotesToVault() async {
    final vaultMap = {'notes': notes.map((n) => n.toJson()).toList()};
    final vaultString = json.encode(vaultMap);

    _showLoading();
    try {
      final currentPwd = await SecureStorage.getMasterPassword();
      if (currentPwd != null) {
        await VaultCrypto.encryptAndSaveVault(
          plainText: vaultString,
          password: currentPwd,
        );
      } else {
        // no pwd
      }
    } on FormatException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Errore nel formato dei dati')),
        );
      }
    } on Exception catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Errore durante il salvataggio del vault')),
        );
      }
    } finally {
      if (mounted) Navigator.of(context).pop(); // chiudi loading
    }
  }

  Future<void> _addNote() async {
    // Animazione per apertura pagina di aggiunta (espansione centrale)
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            EditPage(lastId: _nextId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final scale = Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          );
          final fade = Tween<double>(begin: 0.0, end: 1.0).animate(animation);
          return ScaleTransition(
            scale: scale,
            child: FadeTransition(
              opacity: fade,
              child: child,
            ),
          );
        },
      ),
    );

    if (result != null) {
      setState(() {
        notes.add(result);
        _nextId++;
      });
      await _saveNotesToVault();
    }
  }

  void _deleteNote(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Conferma eliminazione'),
        content: const Text('Sei sicuro di voler eliminare questa nota? L\'operazione è irreversibile.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              setState(() {
                notes.removeAt(index);
              });
              await _saveNotesToVault();
            },
            child: const Text('Elimina', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _exportVault() async {
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non ci sono note da esportare!')),
      );
      return;
    }

    final vaultMap = {'notes': notes.map((n) => n.toJson()).toList()};
    final vaultString = json.encode(vaultMap);
    Uint8List encryptedData = "" as Uint8List;

    try {
      final currentPwd = await SecureStorage.getMasterPassword();
      if (currentPwd != null) {
        encryptedData = await VaultCrypto.encryptAndSaveVault(
          plainText: vaultString,
          password: currentPwd,
        );
      } else {
        // no pwd
      }

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Seleziona dove salvare il backup',
        fileName: 'zknotes_backup.vault',
        type: FileType.custom,
        allowedExtensions: ['vault']
      );

      if (savePath != null) {
        final file = File(savePath);
        await file.writeAsBytes(encryptedData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup esportato con successo!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore durante l\'esportazione: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Le tue note',
          style: const TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            color: Colors.black,
            tooltip: 'Esporta vault',
            onPressed: () async {
              final confirmed = await _showExportInfoDialog(context);
              if (!confirmed) return;
              await _exportVault();
            },
          ),
          IconButton(
            icon: Icon(Icons.settings),
            color: Colors.black,
            tooltip: 'Impostazioni',
            onPressed: () {
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const SettingsPage(),
                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                    final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
                      CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                    );
                    return FadeTransition(
                      opacity: fadeAnimation,
                      child: child,
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            //colors: [Color(0xFF2C5364), Color(0xFF203A43), Color(0xFF0F2027)],
            colors: [Color(0xFFE1F5FE), Color(0xFFB2EBF2), Color(0xFFB3E5FC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      child: notes.isEmpty
      ? const Center(
          child: Text(
            'Nessuna nota',
            style: TextStyle(color: Colors.black),
          ),
        )
      : SafeArea(  // Protegge da sovrapposizioni di status bar, notch, e appbar
          child: ListView.builder(
            itemCount: notes.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final note = notes[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.05),
                            Colors.black.withValues(alpha: 0.15),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        title: Text(
                          note.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            note.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: Colors.black),
                          ),
                        ),
                        onTap: () async {
                          // Animazione per apertura pagina di modifica (espansione centrale)
                          final updatedNote = await Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (context, animation, secondaryAnimation) =>
                                  EditPage(currentNote: note),
                              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                final scale = Tween<double>(begin: 0.8, end: 1.0).animate(
                                  CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                                );
                                final fade = Tween<double>(begin: 0.0, end: 1.0).animate(animation);
                                return ScaleTransition(
                                  scale: scale,
                                  child: FadeTransition(
                                    opacity: fade,
                                    child: child,
                                  ),
                                );
                              },
                            ),
                          );


                          if (updatedNote != null) {
                            setState(() {
                              notes[index] = updatedNote;
                            });
                            await _saveNotesToVault();
                          }
                        },
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () => _deleteNote(index),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: Container(
        decoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        child: FloatingActionButton(
          onPressed: _addNote,
          backgroundColor: Colors.white,
          elevation: 6,
          child: const Icon(Icons.add, color: Colors.black),
        ),
      ),
    );
  }
}