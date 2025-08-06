import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zk_notes/models/note.dart';
import 'package:zk_notes/services/auto_logout_mixin.dart';

class EditPage extends StatefulWidget {
  final Note? currentNote;
  final int? lastId;

  const EditPage({
    super.key,
    this.currentNote,
    this.lastId,
  });

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> with WidgetsBindingObserver, AutoLogoutMixin {
  late TextEditingController _titleController;
  late TextEditingController _contentController;

  static const int _maxTitleLength = 100;
  static const int _maxContentLength = 1000;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.currentNote?.title ?? '');
    _contentController = TextEditingController(text: widget.currentNote?.content ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _saveNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La nota non può essere vuota!')),
      );
      return;
    }

    final id = widget.currentNote?.id ?? widget.lastId!;
    final newNote = Note(id: id, title: title, content: content);

    Navigator.of(context).pop(newNote);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.currentNote != null;

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(isEditing ? 'Modifica nota' : 'Aggiungi nota'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.save, color: Colors.black),
            onPressed: _saveNote,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Sfondo sfumato
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFe2e2e2), Color(0xFFc9d6ff)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          // Form glass centrato e scrollabile
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 100),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _titleController,
                          maxLength: _maxTitleLength,
                          maxLengthEnforcement: MaxLengthEnforcement.enforced,
                          decoration: InputDecoration(
                            labelText: 'Titolo',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.2),
                            counterText: '${_titleController.text.length} / $_maxTitleLength',
                            counterStyle: TextStyle(
                              color: _titleController.text.length >= _maxTitleLength
                                  ? Colors.red
                                  : Colors.grey[300],
                            ),
                          ),
                          style: const TextStyle(color: Colors.black),
                          onChanged: (_) => setState(() {}),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(_maxTitleLength),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _contentController,
                          minLines: 10,
                          maxLines: 10,
                          maxLength: _maxContentLength,
                          maxLengthEnforcement: MaxLengthEnforcement.enforced,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            labelText: 'Contenuto',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.2),
                            alignLabelWithHint: true,
                            counterStyle: TextStyle(
                              color: _contentController.text.length >= _maxContentLength
                                  ? Colors.red
                                  : Colors.grey[300],
                            ),
                          ),
                          style: const TextStyle(color: Colors.black),
                          onChanged: (_) => setState(() {}),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(_maxContentLength),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
