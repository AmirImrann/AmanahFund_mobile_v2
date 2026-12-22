import 'dart:io';

import 'package:flutter/material.dart';

import 'api.dart';
import 'camera_field.dart';
import 'theme.dart';

class UploadProof extends StatefulWidget {
  /// Selects this fund when the page is opened from a request.
  final int? initialRequestId;

  const UploadProof({super.key, this.initialRequestId});

  @override
  State<UploadProof> createState() => _UploadProofState();
}

class _UploadProofState extends State<UploadProof> {
  final descriptionController = TextEditingController();

  List<Map<String, dynamic>> funds = [];
  late int? selectedRequestId = widget.initialRequestId;
  File? photo;

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final data = readList(await Api.get('/approved-requests'));
      if (!mounted) return;

      setState(() {
        funds = data;

        if (!data.any((item) => item['fund_request_id'] == selectedRequestId)) {
          selectedRequestId = null;
        }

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

  Future<void> submitProof() async {
    final description = descriptionController.text.trim();
    final problem = selectedRequestId == null
        ? 'Choose a fund.'
        : photo == null
            ? 'Take a photo first.'
            : description.isEmpty
                ? 'Describe what the photo shows.'
                : null;

    if (problem != null) {
      showMessage(context, problem, isError: true);
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await Api.upload(
        '/proofs',
        fields: {
          'fund_request_id': '$selectedRequestId',
          'description': description,
        },
        files: [UploadFile('image_proof', photo!.path)],
      );
      if (!mounted) return;

      showMessage(context, 'Proof uploaded. Donors can now see it.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() => isSubmitting = false);
      showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Proof')),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        onRetry: load,
        builder: (_) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const PageHeading(
              'Show how the money was used',
              subtitle: 'Donors whose slots paid for this fund will see your '
                  'photo and description.',
            ),
            const SizedBox(height: 20),
            if (funds.isEmpty)
              const InfoCard(
                'No funds have been released yet. A request appears here '
                'after the admin allocates its funds.',
              )
            else ...[
              AppCard(child: _fields()),
              const SizedBox(height: 20),
              SubmitButton(
                label: 'Upload proof',
                busy: isSubmitting,
                onPressed: submitProof,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fields() {
    return Column(
      children: [
        LabeledField(
          label: 'Fund',
          child: DropdownButtonFormField<int>(
            value: selectedRequestId,
            isExpanded: true,
            hint: const Text('Choose a fund'),
            items: [
              for (final item in funds)
                DropdownMenuItem(
                  value: item['fund_request_id'] as int,
                  child: Text(
                    '${item['title']} '
                    '(${_proofLabel(toNumber(item['proofs_count']).toInt())})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: isSubmitting
                ? null
                : (value) => setState(() => selectedRequestId = value),
          ),
        ),
        LabeledField(
          label: 'Photo',
          help: 'Taken with the camera only. Gallery and edited photos are '
              'not accepted.',
          child: CameraField(
            photo: photo,
            enabled: !isSubmitting,
            onChanged: (file) => setState(() => photo = file),
          ),
        ),
        LabeledField(
          label: 'Description',
          child: TextField(
            controller: descriptionController,
            enabled: !isSubmitting,
            minLines: 3,
            maxLines: 6,
            maxLength: 5000,
            decoration: const InputDecoration(
              hintText: 'Example: Food packs ready for 10 families',
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }

  String _proofLabel(int count) => switch (count) {
        0 => 'no proof yet',
        1 => '1 photo',
        _ => '$count photos',
      };
}
