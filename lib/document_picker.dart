import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';

/// Button and file list for invoices and supporting documents.
/// The limits match the ones Laravel checks.
class DocumentPicker extends StatelessWidget {
  static const maxFiles = 5;
  static const maxBytes = 10 * 1024 * 1024;

  final String label;
  final String help;
  final List<PlatformFile> files;
  final bool enabled;
  final ValueChanged<List<PlatformFile>> onChanged;

  const DocumentPicker({
    super.key,
    required this.label,
    required this.help,
    required this.files,
    required this.enabled,
    required this.onChanged,
  });

  static List<UploadFile> toUploads(String field, List<PlatformFile> files) {
    return [
      for (final file in files)
        if (file.path != null) UploadFile(field, file.path!, name: file.name),
    ];
  }

  Future<void> _pick(BuildContext context) async {
    FilePickerResult? result;

    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: true,
      );
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Could not open your files.', isError: true);
      }
      return;
    }

    // Nothing selected: keep the files that were already added.
    if (result == null || !context.mounted) return;

    final updated = [...files];
    var problem = '';

    for (final file in result.files) {
      if (file.path == null || updated.any((old) => old.path == file.path)) {
        continue;
      }

      if (file.size > maxBytes) {
        problem = '${file.name} is larger than 10 MB, so it was not added.';
      } else if (updated.length >= maxFiles) {
        problem = 'You can add up to $maxFiles files here.';
      } else {
        updated.add(file);
      }
    }

    onChanged(updated);
    if (problem.isNotEmpty) showMessage(context, problem, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      help: help,
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: enabled ? () => _pick(context) : null,
              icon: const Icon(Icons.attach_file, size: 20),
              label: const Text('Add files'),
            ),
          ),
          for (final file in files)
            Row(
              children: [
                const Icon(
                  Icons.description_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove ${file.name}',
                  onPressed: enabled
                      ? () => onChanged(
                            files.where((item) => item != file).toList(),
                          )
                      : null,
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
