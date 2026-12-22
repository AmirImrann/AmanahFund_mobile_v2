import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';

class OrganizationTabungPage extends StatefulWidget {
  const OrganizationTabungPage({super.key});

  @override
  State<OrganizationTabungPage> createState() => _OrganizationTabungPageState();
}

class _OrganizationTabungPageState extends State<OrganizationTabungPage> {
  List<Map<String, dynamic>> tabungs = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = readList(await Api.get('/organization/tabungs'));
      if (!mounted) return;

      setState(() {
        tabungs = data;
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

  Future<void> openForm([Map<String, dynamic>? tabung]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TabungFormPage(tabung: tabung)),
    );

    if (saved == true && mounted) await load();
  }

  Future<void> closeTabung(Map<String, dynamic> tabung) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Close ${tabung['tabung_name']}?'),
        content: const Text(
          'It will stop accepting donations and new fund requests, and it '
              'cannot be opened again. Its balance and history are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Close Tabung'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await Api.send(
        'PATCH',
        '/organization/tabungs/${tabung['tabung_id']}/close',
      );
      if (!mounted) return;

      showMessage(context, 'Tabung closed.');
      await load();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tabungs')),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        onRetry: load,
        builder: (_) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const PageHeading(
              'Your Tabungs',
              subtitle: 'Donors choose one of your active Tabungs on the '
                  'website.',
            ),
            const SizedBox(height: 20),
            SubmitButton(
              label: 'Create a Tabung',
              busy: false,
              onPressed: openForm,
            ),
            const SizedBox(height: 20),
            if (tabungs.isEmpty)
              const InfoCard('You have not created a Tabung yet.'),
            for (final item in tabungs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _tabungCard(item),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tabungCard(Map<String, dynamic> tabung) {
    final isActive = tabung['status'] == 'Active';
    final description = tabung['description']?.toString() ?? '';
    final donated = toNumber(tabung['total_donation']);
    final target = toNumber(tabung['target_amount']);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tabung['tabung_name']?.toString() ?? 'Tabung',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              StatusPill(
                isActive ? 'Active' : 'Closed',
                tone: isActive ? PillTone.green : PillTone.grey,
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description, style: const TextStyle(color: AppColors.muted)),
          ],
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              text: money(donated),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
              children: [
                TextSpan(
                  text: target > 0 ? ' of ${money(target)} target' : ' donated',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          if (target > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (donated / target).clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                backgroundColor: const Color(0xFFF1F5F9),
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          _row('Released to approved funds', tabung['total_allocated']),
          _row(
            'Operating cost (${rateText(tabung['operating_cost_rate'])}%)',
            tabung['operating_cost_collected'],
          ),
          _row('Available', tabung['available_balance'], strong: true),
          if (isActive) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openForm(tabung),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () => closeTabung(tabung),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, dynamic value, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Text(
            money(value),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: strong ? AppColors.primary : AppColors.heading,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows 5.00 as 5 and 7.50 as 7.5.
String rateText(dynamic value) {
  final rate = toNumber(value);

  return rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : '$rate';
}

class TabungFormPage extends StatefulWidget {
  final Map<String, dynamic>? tabung;

  const TabungFormPage({super.key, this.tabung});

  @override
  State<TabungFormPage> createState() => _TabungFormPageState();
}

class _TabungFormPageState extends State<TabungFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final nameController = _controller('tabung_name');
  late final descriptionController = _controller('description');
  late final targetController = TextEditingController(text: _startingTarget());
  late final rateController = TextEditingController(
    text: rateText(widget.tabung?['operating_cost_rate']),
  );

  bool isSaving = false;

  TextEditingController _controller(String field) {
    return TextEditingController(text: widget.tabung?[field]?.toString() ?? '');
  }

  /// A target of 0 means no target, so the field starts empty.
  String _startingTarget() {
    final target = widget.tabung?['target_amount'];

    return toNumber(target) > 0 ? target.toString() : '';
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    targetController.dispose();
    rateController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    final id = widget.tabung?['tabung_id'];
    final description = descriptionController.text.trim();
    final target = double.tryParse(targetController.text.trim()) ?? 0;

    try {
      await Api.send(
        id == null ? 'POST' : 'PUT',
        id == null ? '/organization/tabungs' : '/organization/tabungs/$id',
        body: {
          'tabung_name': nameController.text.trim(),
          'description': description.isEmpty ? null : description,
          'target_amount': target > 0 ? target : null,
          'operating_cost_rate': double.parse(rateController.text.trim()),
        },
      );
      if (!mounted) return;

      showMessage(context, id == null ? 'Tabung created.' : 'Tabung updated.');
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() => isSaving = false);
      showMessage(context, error.message, isError: true);
    }
  }

  String? validateRate(String? value) {
    final rate = double.tryParse(value?.trim() ?? '');

    return rate == null || !(rate >= 0 && rate <= 10)
        ? 'Enter a number from 0 to 10'
        : null;
  }

  String? validateTarget(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;

    final amount = double.tryParse(text);

    // 0 is allowed and means no target.
    return amount == null || !amount.isFinite || (amount != 0 && amount < 0.01)
        ? 'Enter a valid amount, or leave it empty'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tabung != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Tabung' : 'New Tabung')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              AppCard(
                child: Column(
                  children: [
                    LabeledField(
                      label: 'Name',
                      child: TextFormField(
                        controller: nameController,
                        enabled: !isSaving,
                        maxLength: 255,
                        decoration: const InputDecoration(
                          hintText: 'Example: Tabung Makanan Asnaf',
                          counterText: '',
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter a name'
                            : null,
                      ),
                    ),
                    LabeledField(
                      label: 'Description (optional)',
                      child: TextFormField(
                        controller: descriptionController,
                        enabled: !isSaving,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 5000,
                        decoration: const InputDecoration(
                          hintText: 'What donations to this Tabung are for',
                          counterText: '',
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'Target amount (optional)',
                      help: 'Leave it empty if there is no target.',
                      child: TextFormField(
                        controller: targetController,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(prefixText: 'RM '),
                        validator: validateTarget,
                      ),
                    ),
                    LabeledField(
                      label: 'Operating cost (0% to 10%)',
                      help: 'Added on top of each new donation for costs such '
                          'as transport and staff. Donors see it before '
                          'they pay.',
                      child: TextFormField(
                        controller: rateController,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(suffixText: '%'),
                        validator: validateRate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SubmitButton(
                label: isEditing ? 'Save changes' : 'Create Tabung',
                busy: isSaving,
                onPressed: save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}