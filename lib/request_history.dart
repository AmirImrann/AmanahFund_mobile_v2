import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'document_picker.dart';
import 'theme.dart';
import 'upload_proof.dart';

/// True when the admin asked for the newest proof photo to be taken again.
bool needsRetake(Map<String, dynamic> request) {
  final proof = request['latest_proof'];

  return proof is Map && proof['review_status'] == 'Retake';
}

class RequestHistory extends StatefulWidget {
  const RequestHistory({super.key});

  @override
  State<RequestHistory> createState() => _RequestHistoryState();
}

class _RequestHistoryState extends State<RequestHistory> {
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = readList(await Api.get('/fund-requests'));
      if (!mounted) return;

      setState(() {
        requests = data;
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

  Future<void> openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fund Requests')),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        onRetry: load,
        builder: (_) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const PageHeading(
              'Fund Requests',
              subtitle: 'Follow each request from review to proof.',
            ),
            const SizedBox(height: 20),
            if (requests.isEmpty)
              const InfoCard('You have not submitted a fund request yet.'),
            for (final item in requests)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _requestCard(item),
              ),
          ],
        ),
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> item) {
    final status = item['approval_status']?.toString() ?? 'Pending';
    final description = item['description']?.toString() ?? '';
    final reason = item['rejection_reason']?.toString() ?? '';
    final feedback = item['admin_feedback']?.toString() ?? '';
    final tabung = item['tabung'];
    final needsDocuments = status == 'Additional Documents Required';
    final isReleased = item['allocation'] != null;
    final proofCount = toNumber(item['proofs_count']).toInt();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill.request(status),
          const SizedBox(height: 12),
          Text(
            item['title']?.toString() ?? 'Untitled request',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.heading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              'FR${item['fund_request_id']}',
              if (tabung is Map) '${tabung['tabung_name']}',
              formatDate(item['request_date']),
            ].join(' · '),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          _amount('Requested', item['amount_requested']),
          if (status == 'Approved')
            _amount('Approved', item['amount_approved']),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(description, style: const TextStyle(color: AppColors.text)),
          ],
          if (status == 'Rejected' && reason.isNotEmpty)
            _note('Reason: $reason'),
          if (needsDocuments) ...[
            if (feedback.isNotEmpty) _note('Admin: $feedback'),
            const SizedBox(height: 16),
            SubmitButton(
              label: 'Add documents',
              busy: false,
              onPressed: () => openPage(AdditionalDocumentsPage(request: item)),
            ),
          ],
          if (status == 'Approved') ...[
            const SizedBox(height: 16),
            _progress([
              ('Approved', true),
              ('Funds released', isReleased),
              ('Proof uploaded', proofCount > 0),
            ]),
          ],
          if (needsRetake(item))
            _note(
              'New photo needed: ${item['latest_proof']['review_note'] ?? ''}',
            ),
          if (isReleased) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => openPage(
                  UploadProof(initialRequestId: item['fund_request_id'] as int),
                ),
                icon: const Icon(Icons.photo_camera_outlined, size: 20),
                label: Text(
                  needsRetake(item)
                      ? 'Take a new photo'
                      : proofCount == 0
                          ? 'Upload proof'
                          : 'Add another photo ($proofCount uploaded)',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _amount(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          Text(
            money(value),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(color: Color(0xFF92400E))),
    );
  }

  /// The same progress bars as the website's Donation Proof page.
  Widget _progress(List<(String, bool)> steps) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, (label, done)) in steps.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  color: done ? AppColors.primary : AppColors.border,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: done ? AppColors.heading : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class AdditionalDocumentsPage extends StatefulWidget {
  final Map<String, dynamic> request;

  const AdditionalDocumentsPage({super.key, required this.request});

  @override
  State<AdditionalDocumentsPage> createState() =>
      _AdditionalDocumentsPageState();
}

class _AdditionalDocumentsPageState extends State<AdditionalDocumentsPage> {
  List<PlatformFile> invoices = [];
  List<PlatformFile> evidences = [];
  bool isUploading = false;

  Future<void> upload() async {
    if (invoices.isEmpty && evidences.isEmpty) {
      showMessage(context, 'Add at least one file.', isError: true);
      return;
    }

    setState(() => isUploading = true);

    try {
      await Api.upload(
        '/fund-requests/${widget.request['fund_request_id']}'
        '/additional-documents',
        files: [
          ...DocumentPicker.toUploads('invoice_files[]', invoices),
          ...DocumentPicker.toUploads('evidence_files[]', evidences),
        ],
      );
      if (!mounted) return;

      showMessage(context, 'Documents sent. The admin will review them.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() => isUploading = false);
      showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedback = widget.request['admin_feedback']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Add Documents')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PageHeading(
            widget.request['title']?.toString() ?? 'Fund request',
            subtitle: feedback.isEmpty ? null : 'Admin: $feedback',
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                DocumentPicker(
                  label: 'Invoices or quotations',
                  help: 'PDF, JPG or PNG. Up to 5 files, 10 MB each.',
                  files: invoices,
                  enabled: !isUploading,
                  onChanged: (files) => setState(() => invoices = files),
                ),
                DocumentPicker(
                  label: 'Supporting documents',
                  help: 'Same file limits.',
                  files: evidences,
                  enabled: !isUploading,
                  onChanged: (files) => setState(() => evidences = files),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SubmitButton(
            label: 'Send documents',
            busy: isUploading,
            onPressed: upload,
          ),
        ],
      ),
    );
  }
}
