import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'document_picker.dart';
import 'theme.dart';

class SubmitRequest extends StatefulWidget {
  const SubmitRequest({super.key});

  @override
  State<SubmitRequest> createState() => _SubmitRequestState();
}

class _SubmitRequestState extends State<SubmitRequest> {
  /// These IDs match the categories table in Laravel.
  static const categories = {
    1: 'Education',
    2: 'Food',
    3: 'Healthcare',
    4: 'Infrastructure',
    5: 'Welfare',
    6: 'Others',
  };

  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final amountController = TextEditingController();

  List<Map<String, dynamic>> tabungs = [];
  List<PlatformFile> invoiceFiles = [];
  List<PlatformFile> evidenceFiles = [];
  int? selectedTabungId;
  int? selectedCategoryId;

  bool isLoading = true;
  bool isSubmitting = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    loadTabungs();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> loadTabungs() async {
    try {
      final data = readList(await Api.get('/organization/tabungs'));
      if (!mounted) return;

      setState(() {
        // Laravel does not accept requests for closed Tabungs.
        tabungs = data.where((item) => item['status'] == 'Active').toList();

        if (!tabungs.any((item) => item['tabung_id'] == selectedTabungId)) {
          selectedTabungId = null;
        }

        loadError = null;
        isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        loadError = error.message;
        isLoading = false;
      });
    }
  }

  Future<void> submitRequest() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Check the fields marked in red.', isError: true);
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final result = await Api.upload(
        '/fund-requests',
        fields: {
          'tabung_id': '$selectedTabungId',
          'category_id': '$selectedCategoryId',
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
          'amount_requested': amountController.text.trim(),
        },
        files: [
          ...DocumentPicker.toUploads('invoice_files[]', invoiceFiles),
          ...DocumentPicker.toUploads('evidence_files[]', evidenceFiles),
        ],
      );
      if (!mounted) return;

      showMessage(context, result['message']?.toString() ?? 'Submitted.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() => isSubmitting = false);
      showMessage(context, error.message, isError: true);
    }
  }

  String? validateAmount(String? value) {
    final amount = double.tryParse(value?.trim() ?? '');

    // Funds are released in RM10 slots.
    if (amount == null || !amount.isFinite || amount < 10) {
      return 'Enter at least RM 10';
    }

    return amount % 10 == 0 ? null : 'Use a multiple of RM 10, such as 250';
  }

  String? Function(String?) notEmpty(String message) {
    return (value) => (value ?? '').trim().isEmpty ? message : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit Request')),
      body: LoadState(
        loading: isLoading,
        error: loadError,
        onRetry: loadTabungs,
        builder: (_) => tabungs.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  InfoCard(
                    'You have no active Tabung. '
                    'Create one from the Tabungs page first.',
                  ),
                ],
              )
            : _form(),
      ),
    );
  }

  Widget _form() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeading(
              'Request funds',
              subtitle: 'The admin reviews every request before funds are '
                  'released from your Tabung.',
            ),
            const SizedBox(height: 20),
            AppCard(child: _fields()),
            const SizedBox(height: 20),
            SubmitButton(
              label: 'Submit request',
              busy: isSubmitting,
              onPressed: submitRequest,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fields() {
    return Column(
      children: [
        LabeledField(
          label: 'Tabung',
          child: DropdownButtonFormField<int>(
            value: selectedTabungId,
            isExpanded: true,
            hint: const Text('Choose a Tabung'),
            items: [
              for (final item in tabungs)
                DropdownMenuItem(
                  value: item['tabung_id'] as int,
                  child: Text(
                    '${item['tabung_name']} '
                    '(${money(item['available_balance'])} available)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: isSubmitting
                ? null
                : (value) => setState(() => selectedTabungId = value),
            validator: (value) => value == null ? 'Choose a Tabung' : null,
          ),
        ),
        LabeledField(
          label: 'Title',
          child: TextFormField(
            controller: titleController,
            enabled: !isSubmitting,
            maxLength: 255,
            decoration: const InputDecoration(
              hintText: 'Example: School supplies for 20 students',
              counterText: '',
            ),
            validator: notEmpty('Enter a title'),
          ),
        ),
        LabeledField(
          label: 'Category',
          child: DropdownButtonFormField<int>(
            value: selectedCategoryId,
            isExpanded: true,
            hint: const Text('Choose a category'),
            items: [
              for (final entry in categories.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: isSubmitting
                ? null
                : (value) => setState(() => selectedCategoryId = value),
            validator: (value) => value == null ? 'Choose a category' : null,
          ),
        ),
        LabeledField(
          label: 'Amount',
          help: 'In multiples of RM 10, because donations are RM 10 slots.',
          child: TextFormField(
            controller: amountController,
            enabled: !isSubmitting,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(prefixText: 'RM '),
            validator: validateAmount,
          ),
        ),
        LabeledField(
          label: 'Description',
          child: TextFormField(
            controller: descriptionController,
            enabled: !isSubmitting,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Explain how the money will be used',
            ),
            validator: notEmpty('Enter a description'),
          ),
        ),
        DocumentPicker(
          label: 'Invoices or quotations (optional)',
          help: 'PDF, JPG or PNG. Up to 5 files, 10 MB each.',
          files: invoiceFiles,
          enabled: !isSubmitting,
          onChanged: (files) => setState(() => invoiceFiles = files),
        ),
        DocumentPicker(
          label: 'Supporting documents (optional)',
          help: 'Proposals, budgets or letters. Same file limits.',
          files: evidenceFiles,
          enabled: !isSubmitting,
          onChanged: (files) => setState(() => evidenceFiles = files),
        ),
      ],
    );
  }
}
