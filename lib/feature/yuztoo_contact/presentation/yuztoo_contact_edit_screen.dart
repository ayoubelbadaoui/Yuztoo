import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/app_logo.dart';
import '../../../core/shared/widgets/back_button.dart';
import '../../../core/shared/widgets/yuztoo_tab_header.dart';
import '../../../core/utils/email_validator.dart' show EmailValidator;
import '../../storage/application/providers.dart' show uploadLogoProvider;
import '../application/providers.dart';
import '../domain/entities/restons_proches_profile.dart';

part 'yuztoo_contact_edit_screen.part.dart';

/// Owner-only editor for every field on the Restons proches page.
class YuztooContactEditScreen extends ConsumerStatefulWidget {
  const YuztooContactEditScreen({super.key, required this.initial});

  final RestonsProchesProfile initial;

  @override
  ConsumerState<YuztooContactEditScreen> createState() =>
      _YuztooContactEditScreenState();
}

class _YuztooContactEditScreenState
    extends ConsumerState<YuztooContactEditScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _websiteCtrl;

  String? _photoUrl;
  bool _saving = false;
  bool _uploadingPhoto = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _nameCtrl = TextEditingController(text: p.personName);
    _titleCtrl = TextEditingController(text: p.roleTitle);
    _bioCtrl = TextEditingController(text: p.bio);
    _phoneCtrl = TextEditingController(text: p.phone);
    _emailCtrl = TextEditingController(text: p.email);
    _addressCtrl = TextEditingController(text: p.address);
    _websiteCtrl = TextEditingController(text: p.website);
    _photoUrl = p.photoUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _bioCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _buildEditUi(context);

  // State changes stay in the State class: setState is protected, so the UI
  // extension in the part file only reads state and calls these methods.

  Future<void> _pickAndUploadPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: MerchantColors.navyCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: MerchantColors.gold),
              title: Text('Galerie',
                  style: GoogleFonts.outfit(color: MerchantColors.textWhite)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_camera_outlined, color: MerchantColors.gold),
              title: Text('Appareil photo',
                  style: GoogleFonts.outfit(color: MerchantColors.textWhite)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    final result = await ref.read(uploadLogoProvider).call(
          filePath: picked.path,
          merchantId: widget.initial.merchantId,
        );
    if (!mounted) return;
    setState(() => _uploadingPhoto = false);

    result.fold(
      (f) => _showError(f.message),
      (url) => setState(() => _photoUrl = url),
    );
  }

  Future<void> _save(BuildContext context) async {
    final email = _emailCtrl.text.trim();
    if (_nameCtrl.text.trim().isEmpty) {
      _showError('Le nom est requis.');
      return;
    }
    if (email.isEmpty || !EmailValidator.isValid(email)) {
      _showError('Adresse e-mail invalide.');
      return;
    }

    setState(() => _saving = true);
    final profile = widget.initial.copyWith(
      personName: _nameCtrl.text,
      roleTitle: _titleCtrl.text,
      bio: _bioCtrl.text,
      phone: _phoneCtrl.text,
      email: email,
      address: _addressCtrl.text,
      website: _websiteCtrl.text,
      photoUrl: _photoUrl,
    );
    final result =
        await ref.read(restonsProchesRepositoryProvider).saveProfile(profile);
    if (!mounted) return;
    setState(() => _saving = false);

    result.fold(
      (f) => _showError(f.message),
      (_) {
        ref.invalidate(yuztooContactProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profil mis à jour',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
            backgroundColor: MerchantColors.gold,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).maybePop();
      },
    );
  }
}
