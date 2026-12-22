import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'config.dart';
import 'theme.dart';

class OrganizationProfilePage extends StatefulWidget {
  const OrganizationProfilePage({super.key});

  @override
  State<OrganizationProfilePage> createState() =>
      _OrganizationProfilePageState();
}

class _OrganizationProfilePageState extends State<OrganizationProfilePage> {
  final _picker = ImagePicker();
  final nameController = TextEditingController();
  final typeController = TextEditingController();
  final contactController = TextEditingController();
  final addressController = TextEditingController();
  final descriptionController = TextEditingController();

  Map<String, dynamic> organization = {};
  File? newProfileImage;
  File? newCoverImage;

  bool isLoading = true;
  bool isSaving = false;
  bool isEditing = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    nameController.dispose();
    typeController.dispose();
    contactController.dispose();
    addressController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  String field(String key) => organization[key]?.toString() ?? '';

  Future<void> load() async {
    try {
      final result = await Api.get('/organization/profile');
      await _show(result);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.message;
        isLoading = false;
      });
    }
  }

  Future<void> _show(Map<String, dynamic> result) async {
    final data = Map<String, dynamic>.from(result['organization'] as Map);

    // The dashboard greets the organization by this name.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', data['organization_name']?.toString() ?? '');

    if (!mounted) return;

    setState(() {
      organization = data;
      errorMessage = null;
      isLoading = false;
      _resetForm();
    });
  }

  void _resetForm() {
    nameController.text = field('organization_name');
    typeController.text = field('organization_type');
    contactController.text = field('contact_no');
    addressController.text = field('address');
    descriptionController.text = field('description');
    newProfileImage = null;
    newCoverImage = null;
    isEditing = false;
    isSaving = false;
  }

  Future<void> pickImage({required bool isCover}) async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null || !mounted) return;

      setState(() {
        if (isCover) {
          newCoverImage = File(image.path);
        } else {
          newProfileImage = File(image.path);
        }
      });
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Could not open your photos.', isError: true);
    }
  }

  Future<void> save() async {
    if (nameController.text.trim().isEmpty) {
      showMessage(context, 'Enter the organization name.', isError: true);
      return;
    }

    setState(() => isSaving = true);

    try {
      final result = await Api.upload(
        '/organization/profile',
        fields: {
          'organization_name': nameController.text.trim(),
          'organization_type': typeController.text.trim(),
          'contact_no': contactController.text.trim(),
          'address': addressController.text.trim(),
          'description': descriptionController.text.trim(),
        },
        files: [
          if (newProfileImage != null)
            UploadFile('profile_image', newProfileImage!.path),
          if (newCoverImage != null)
            UploadFile('cover_image', newCoverImage!.path),
        ],
      );

      await _show(result);
      if (mounted) showMessage(context, 'Profile updated.');
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() => isSaving = false);
      showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Profile' : 'Organization Profile'),
      ),
      body: LoadState(
        loading: isLoading,
        error: errorMessage,
        // Pulling to refresh must not erase unsaved changes.
        onRetry: () async {
          if (!isEditing) await load();
        },
        builder: (_) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: isEditing ? _editView() : _readView(),
        ),
      ),
    );
  }

  Widget _readView() {
    final user = organization['user'];

    return Column(
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cover(),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    _logo(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: PageHeading(
                        field('organization_name'),
                        subtitle: field('organization_type').isEmpty
                            ? 'Charitable organization'
                            : field('organization_type'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            children: [
              _detail('Registration number', field('registration_no')),
              _detail(
                'Email',
                user is Map ? user['email']?.toString() ?? '' : '',
              ),
              _detail('Contact number', field('contact_no')),
              _detail('Address', field('address')),
              _detail('Description', field('description')),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SubmitButton(
          label: 'Edit profile',
          busy: false,
          onPressed: () => setState(() => isEditing = true),
        ),
      ],
    );
  }

  Widget _editView() {
    return Column(
      children: [
        AppCard(
          child: Column(
            children: [
              LabeledField(
                label: 'Cover image',
                child: _imageEditor(
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _cover(),
                  ),
                  () => pickImage(isCover: true),
                ),
              ),
              LabeledField(
                label: 'Profile image',
                child: _imageEditor(_logo(), () => pickImage(isCover: false)),
              ),
              _input('Organization name', nameController, maxLength: 255),
              _input('Organization type', typeController, maxLength: 255),
              _input(
                'Contact number',
                contactController,
                maxLength: 30,
                keyboardType: TextInputType.phone,
              ),
              _input('Address', addressController, maxLines: 3),
              _input('Description', descriptionController, maxLines: 6),
              const Text(
                'Contact the admin to change your email or registration number.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SubmitButton(label: 'Save changes', busy: isSaving, onPressed: save),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: isSaving ? null : () => setState(_resetForm),
            child: const Text('Cancel'),
          ),
        ),
      ],
    );
  }

  Widget _imageEditor(Widget preview, VoidCallback onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        preview,
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: isSaving ? null : onPick,
          child: const Text('Choose image'),
        ),
      ],
    );
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    return LabeledField(
      label: label,
      child: TextField(
        controller: controller,
        enabled: !isSaving,
        minLines: maxLines == 1 ? 1 : 2,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        decoration: const InputDecoration(counterText: ''),
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 3),
            Text(
              value.isEmpty ? 'Not provided' : value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover() {
    return Container(
      height: 140,
      width: double.infinity,
      color: const Color(0xFFCCFBF1),
      child: _image(newCoverImage, field('cover_image')),
    );
  }

  Widget _logo() {
    final name = field('organization_name');

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 64,
        height: 64,
        color: AppColors.tint,
        alignment: Alignment.center,
        child: _image(newProfileImage, field('profile_image')) ??
            Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.tintText,
              ),
            ),
      ),
    );
  }

  /// The newly chosen image, the saved one, or nothing.
  Widget? _image(File? chosen, String savedPath) {
    if (chosen != null) {
      return Image.file(
        chosen,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
      );
    }

    if (savedPath.isEmpty) return null;

    return Image.network(
      '$apiBaseUrl/storage/$savedPath',
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.image_outlined, color: AppColors.primary),
    );
  }
}
