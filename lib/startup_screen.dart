import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class StartupScreen extends StatelessWidget {
  final void Function(String dbPath) onDbSelected;
  const StartupScreen({super.key, required this.onDbSelected});

  Future<void> _pickDbFile(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    if (result != null && result.files.single.path != null) {
      onDbSelected(result.files.single.path!);
    }
  }

  Future<void> _createDbFile(BuildContext context) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null) {
      final nameController = TextEditingController();
      final fileName = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Введіть імʼя нової бази'),
          content: TextField(
            controller: nameController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Назва файлу (без .db)'),
            onSubmitted: (_) => Navigator.of(context).pop(nameController.text.trim()),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1A1A1A),
                side: const BorderSide(color: Color(0xFF1A1A1A), width: 1.3),
                minimumSize: const Size(110, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(nameController.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC700),
                foregroundColor: Colors.black,
                minimumSize: const Size(110, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                elevation: 1,
              ),
              child: const Text('Створити'),
            ),
          ],
        ),
      );
      if (fileName != null && fileName.isNotEmpty) {
        final dbPath = '$result/${fileName.endsWith('.db') ? fileName : '$fileName.db'}';
        // Створюємо порожній файл, якщо ще не існує
        final file = File(dbPath);
        if (!await file.exists()) {
          await file.create();
        }
        onDbSelected(dbPath);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.storage_rounded, size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Оберіть або створіть базу даних',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  icon: const Icon(Icons.folder_open),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(220, 48),
                    backgroundColor: const Color(0xFFFFC700),
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    elevation: 1,
                  ),
                  onPressed: () => _pickDbFile(context),
                  label: const Text('Відкрити існуючу базу'),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  icon: const Icon(Icons.create_new_folder),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(220, 48),
                    backgroundColor: const Color(0xFFFFC700),
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    elevation: 1,
                  ),
                  onPressed: () => _createDbFile(context),
                  label: const Text('Створити нову базу'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
