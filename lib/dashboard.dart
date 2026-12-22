import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'organization_profile_page.dart';
import 'organization_tabung_page.dart';
import 'request_history.dart';
import 'submit_request.dart';
import 'suspension_page.dart';
import 'theme.dart';
import 'upload_proof.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> tabungs = [];
  Map<String, dynamic>? suspension;
  String organizationName = 'Organization';
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final results = await Future.wait([
        Api.get('/fund-requests'),
        Api.get('/organization/tabungs'),
        Api.get('/organization/suspension'),
      ]);
      final name = (await SharedPreferences.getInstance()).getString('name');

      if (!mounted) return;

      setState(() {
        requests = readList(results[0]);
        tabungs = readList(results[1]);
        final ban = results[2]['data'];
        suspension = ban is Map ? Map<String, dynamic>.from(ban) : null;
        if (name != null && name.isNotEmpty) organizationName = name;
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

    // Show changes made on the other page.
    if (mounted) await load();
  }

  int countRequests(bool Function(Map<String, dynamic>) test) {
    return requests.where(test).length;
  }

  double sumTabungs(String field) {
    return tabungs.fold(0, (total, item) => total + toNumber(item[field]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const BrandLogo()),
      drawer: _menu(),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        onRetry: load,
        builder: (_) => _content(),
      ),
    );
  }

  /// Same menu order and fixed logout as the website sidebar.
  Widget _menu() {
    final items = <(IconData, String, Widget?)>[
      (Icons.home_outlined, 'Dashboard', null),
      (Icons.savings_outlined, 'Tabungs', const OrganizationTabungPage()),
      (Icons.post_add, 'Submit Request', const SubmitRequest()),
      (Icons.receipt_long_outlined, 'Fund Requests', const RequestHistory()),
      (Icons.photo_camera_outlined, 'Upload Proof', const UploadProof()),
    ];

    return Drawer(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandLogo(size: 24),
                  SizedBox(height: 4),
                  Text(
                    'Organization Portal',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final (icon, label, page) in items)
                    _menuItem(
                      icon,
                      label,
                      selected: page == null,
                      onTap: page == null ? null : () => openPage(page),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _menuItem(
                    Icons.person_outline,
                    'Organization Profile',
                    onTap: () => openPage(const OrganizationProfilePage()),
                  ),
                  _menuItem(
                    Icons.logout,
                    'Logout',
                    color: AppColors.danger,
                    onTap: Api.logout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String label, {
    VoidCallback? onTap,
    bool selected = false,
    Color color = const Color(0xFF475569),
  }) {
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      selected: selected,
      selectedColor: AppColors.tintText,
      selectedTileColor: AppColors.tint,
      iconColor: color,
      textColor: color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: () {
        Navigator.pop(context); // Close the menu first.
        onTap?.call();
      },
    );
  }

  Widget _content() {
    final needsDocuments = countRequests(
      (item) => item['approval_status'] == 'Additional Documents Required',
    );
    final needsProof = countRequests(
      (item) =>
          item['allocation'] != null && toNumber(item['proofs_count']) == 0,
    );
    final needsNewPhoto = countRequests(needsRetake);
    final pending = countRequests(
      (item) => item['approval_status'] == 'Pending',
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PageHeading(
          'Welcome back, $organizationName',
          subtitle: 'Your Tabungs, fund requests and proof in one place.',
        ),
        const SizedBox(height: 20),
        if (suspension != null) ...[
          _suspensionNotice(suspension!),
          const SizedBox(height: 20),
        ],
        _statRow(
          ('Total donated', money(sumTabungs('total_donation'))),
          ('Available', money(sumTabungs('available_balance'))),
        ),
        const SizedBox(height: 12),
        _statRow(
          ('Released to you', money(sumTabungs('total_allocated'))),
          ('Waiting for review', '$pending'),
        ),
        const SizedBox(height: 20),
        if (suspension == null)
          SubmitButton(
            label: 'Submit a fund request',
            busy: false,
            onPressed: () => openPage(const SubmitRequest()),
          ),
        const SizedBox(height: 28),
        const SectionTitle('Needs action'),
        const SizedBox(height: 12),
        _action(
          'Requests that need more documents',
          needsDocuments,
          const RequestHistory(),
        ),
        const SizedBox(height: 10),
        _action(
          'Released funds with no proof yet',
          needsProof,
          const UploadProof(),
        ),
        const SizedBox(height: 10),
        _action(
          'Proof photos to take again',
          needsNewPhoto,
          const RequestHistory(),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SectionTitle('Recent requests'),
            TextButton(
              onPressed: () => openPage(const RequestHistory()),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (requests.isEmpty)
          const InfoCard('You have not submitted a fund request yet.'),
        for (final item in requests.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => openPage(const RequestHistory()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title']?.toString() ?? 'Untitled request',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(money(item['amount_requested'])),
                      StatusPill.request(
                        item['approval_status']?.toString() ?? 'Pending',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _suspensionNotice(Map<String, dynamic> ban) {
    final canAppeal = ban['appeal_status'] == null;

    return AppCard(
      onTap: () => openPage(const SuspensionPage()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusPill('Account suspended', tone: PillTone.red),
          const SizedBox(height: 12),
          Text(
            'Until ${formatDate(ban['ends_at'])}: ${ban['reason']}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Text(
            canAppeal ? 'Read the reason and appeal' : 'View your appeal',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow((String, String) left, (String, String) right) {
    return Row(
      children: [
        Expanded(child: _stat(left.$1, left.$2)),
        const SizedBox(width: 12),
        Expanded(child: _stat(right.$1, right.$2)),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(String label, int count, Widget page) {
    return AppCard(
      onTap: () => openPage(page),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          StatusPill('$count',
              tone: count > 0 ? PillTone.amber : PillTone.grey),
        ],
      ),
    );
  }
}
