import 'dart:io';

import 'package:flutter/material.dart';

import 'api.dart';
import 'camera_field.dart';
import 'theme.dart';

/// Shows why the organization is banned and lets it appeal once.
class SuspensionPage extends StatefulWidget {
  const SuspensionPage({super.key});

  @override
  State<SuspensionPage> createState() => _SuspensionPageState();
}

class _SuspensionPageState extends State<SuspensionPage> {
  final messageController = TextEditingController();

  Map<String, dynamic>? suspension;
  File? photo;
  bool isLoading = true;
  bool isSending = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final data = (await Api.get('/organization/suspension'))['data'];
      if (!mounted) return;

      setState(() {
        suspension = data is Map ? Map<String, dynamic>.from(data) : null;
        errorMessage = null;
        isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.message;
        isLoading = false;
      });
    }
  }

  Future<void> sendAppeal() async {
    final message = messageController.text.trim();

    if (message.length < 10 || photo == null) {
      showMessage(
        context,
        photo == null
            ? 'Take a new photo first.'
            : 'Explain in at least 10 characters.',
        isError: true,
      );
      return;
    }

    setState(() => isSending = true);

    try {
      await Api.upload(
        '/organization/suspension/appeal',
        fields: {'message': message},
        files: [UploadFile('photo', photo!.path)],
      );
      if (!mounted) return;

      showMessage(context, 'Appeal sent. The admin will review it.');
      await load();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    }

    if (mounted) setState(() => isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account Suspended')),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        onRetry: load,
        builder: (_) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: suspension == null
              ? const [
                  InfoCard(
                      'The ban is lifted. You can use your account again.'),
                ]
              : _content(suspension!),
        ),
      ),
    );
  }

  List<Widget> _content(Map<String, dynamic> ban) {
    final appealStatus = ban['appeal_status']?.toString();
    final response = ban['appeal_response']?.toString() ?? '';

    return [
      PageHeading(
        'Suspended until ${formatDate(ban['ends_at'])}',
        subtitle: 'The ban continues until the admin makes a decision. '
            'You cannot receive donations, request funds or upload proof.',
      ),
      const SizedBox(height: 20),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Reason'),
            const SizedBox(height: 6),
            Text(ban['reason']?.toString() ?? ''),
            const SizedBox(height: 16),
            const SectionTitle('Fund'),
            const SizedBox(height: 6),
            Text(ban['fund_title']?.toString() ?? 'Not available'),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (appealStatus == null)
        ..._appealForm()
      else
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusPill(
                appealStatus == 'Rejected'
                    ? 'Appeal rejected'
                    : 'Appeal under review',
                tone:
                    appealStatus == 'Rejected' ? PillTone.red : PillTone.amber,
              ),
              const SizedBox(height: 12),
              Text(ban['appeal_message']?.toString() ?? ''),
              if (response.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Admin: $response',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  List<Widget> _appealForm() {
    return [
      AppCard(
        child: Column(
          children: [
            LabeledField(
              label: 'New photo',
              help: 'Take a new photo of the same items or activity with '
                  'the camera.',
              child: CameraField(
                photo: photo,
                enabled: !isSending,
                onChanged: (file) => setState(() => photo = file),
              ),
            ),
            LabeledField(
              label: 'Your explanation',
              help: 'You can appeal once, so include all the details.',
              child: TextField(
                controller: messageController,
                enabled: !isSending,
                minLines: 4,
                maxLines: 8,
                maxLength: 2000,
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      SubmitButton(
        label: 'Send appeal',
        busy: isSending,
        onPressed: sendAppeal,
      ),
    ];
  }
}
