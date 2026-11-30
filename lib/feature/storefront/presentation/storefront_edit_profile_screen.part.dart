part of 'storefront_edit_profile_screen.dart';

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: StorefrontColors.primaryGold,
        letterSpacing: 2.4,
      ),
    );
  }
}

class _BannerEditable extends StatelessWidget {
  const _BannerEditable({
    required this.imageUrl,
    this.imageFile,
    required this.onTap,
    this.onDelete,
  });
  final String imageUrl;
  final File? imageFile;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  bool get _hasImage =>
      imageFile != null ||
      (imageUrl.isNotEmpty && !imageUrl.contains('aida-public'));

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 128,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _hasImage ? _buildImage() : _buildEmpty(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      decoration: BoxDecoration(
        color: StorefrontColors.primaryGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: StorefrontColors.primaryGold.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 30,
            color: StorefrontColors.primaryGold,
          ),
          SizedBox(height: 8),
          Text(
            'Ajouter une bannière',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: StorefrontColors.textPrimary,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Photo de votre vitrine ou de vos produits, format paysage',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: StorefrontColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    Widget fallback(BuildContext context, Object error, StackTrace? stack) =>
        Container(
          color: Colors.grey[200],
          child: const Icon(
            Icons.image,
            size: 42,
            color: StorefrontColors.textTertiary,
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        imageFile != null
            ? Image.file(imageFile!, fit: BoxFit.cover, errorBuilder: fallback)
            : Image.network(imageUrl,
                fit: BoxFit.cover, errorBuilder: fallback),
        Positioned(
          right: 10,
          bottom: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_outlined,
                    size: 15, color: StorefrontColors.navyDark),
                SizedBox(width: 6),
                Text(
                  'Modifier',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: StorefrontColors.navyDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onDelete != null)
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileEditable extends StatelessWidget {
  const _ProfileEditable({
    required this.imageUrl,
    this.imageFile,
    required this.onTap,
    this.onDelete,
  });
  final String imageUrl;
  final File? imageFile;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  bool get _hasImage =>
      imageFile != null ||
      (imageUrl.isNotEmpty && !imageUrl.contains('aida-public'));

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: GoldGradient.colors,
            ),
          ),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: !_hasImage
                  ? Container(
                      color:
                          StorefrontColors.primaryGold.withValues(alpha: 0.08),
                      child: const Icon(
                        Icons.add_a_photo_outlined,
                        size: 26,
                        color: StorefrontColors.primaryGold,
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        imageFile != null
                            ? Image.file(
                                imageFile!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  color: Colors.grey[200],
                                  child: const Icon(
                                    Icons.person,
                                    size: 36,
                                    color: StorefrontColors.textTertiary,
                                  ),
                                ),
                              )
                            : Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  color: Colors.grey[200],
                                  child: const Icon(
                                    Icons.person,
                                    size: 36,
                                    color: StorefrontColors.textTertiary,
                                  ),
                                ),
                              ),
                        Container(
                          color:
                              StorefrontColors.navyDark.withValues(alpha: 0.4),
                          child: const Center(
                            child: Icon(
                              Icons.photo_camera,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 132,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: StorefrontColors.primaryGold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: StorefrontColors.primaryGold.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: StorefrontColors.primaryGold,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: StorefrontColors.navyDark, size: 26),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressField extends StatelessWidget {
  const _AddressField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.onPlaceSelected,
    this.isRequired = false,
    this.helpText,
    this.onShowHelp,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onPlaceSelected;
  final bool isRequired;
  final String? helpText;
  final void Function(String, String)? onShowHelp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.textSecondary,
                ),
              ),
              if (helpText != null && onShowHelp != null) ...[
                const SizedBox(width: 6),
                Builder(
                  builder: (context) => GestureDetector(
                    onTap: () => onShowHelp!(label, helpText!),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color:
                            StorefrontColors.primaryGold.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.help_outline,
                        size: 12,
                        color: StorefrontColors.primaryGold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        TextField(
          controller: controller,
          readOnly: true,
          onTap: () => _showGooglePlacesPicker(context),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: StorefrontColors.textPrimary,
          ),
          decoration: InputDecoration(
            prefixIcon:
                const Icon(Icons.place, color: StorefrontColors.textTertiary),
            suffixIcon:
                const Icon(Icons.search, color: StorefrontColors.primaryGold),
            hintText: 'Appuyez pour saisir une adresse',
            hintStyle: const TextStyle(
              fontSize: 14,
              color: StorefrontColors.textTertiary,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.grey[200]!,
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.grey[200]!,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: StorefrontColors.primaryGold,
                width: 2,
              ),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  void _showGooglePlacesPicker(BuildContext context) {
    // Free-text address entry. Google Places autocomplete is not wired yet
    // (no API key) — never show an infinite spinner for empty suggestions.
    final searchController = TextEditingController(text: controller.text);

    void applyAddress(String raw) {
      final value = raw.trim();
      if (value.isEmpty) return;
      controller.text = value;
      onPlaceSelected(value);
      onChanged(value);
      Navigator.of(context).pop();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final typed = searchController.text.trim();
          final canConfirm = typed.length >= 3;

          return Container(
            color: Colors.white,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom +
                  MediaQuery.paddingOf(context).bottom,
              top: 16,
              left: 24,
              right: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'Saisir une adresse',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: StorefrontColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'La suggestion automatique n’est pas disponible pour le moment. '
                  'Entrez l’adresse complète puis validez.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: StorefrontColors.textPrimary,
                  ),
                  cursorColor: StorefrontColors.primaryGold,
                  decoration: InputDecoration(
                    hintText: 'Ex. 46 Grande Rue, 90130 Petit-Croix',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: StorefrontColors.textTertiary,
                    ),
                    prefixIcon: const Icon(Icons.place_outlined,
                        color: StorefrontColors.primaryGold),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey[200]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey[200]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: StorefrontColors.primaryGold,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (_) => setModalState(() {}),
                  onSubmitted: applyAddress,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: canConfirm
                        ? () => applyAddress(searchController.text)
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: StorefrontColors.primaryGold,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[200],
                      disabledForegroundColor: Colors.grey[500],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Utiliser cette adresse',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.keyboardType,
    this.prefixIcon,
    this.isRequired = false,
    this.helpText,
    this.isIncomplete = false,
    this.onShowHelp,
    this.maxLines = 1,
    this.onTap,
    this.hint,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// When set, the field is read-only and tapping it runs [onTap] (pickers).
  final VoidCallback? onTap;
  final String? hint;
  final TextInputType? keyboardType;
  final IconData? prefixIcon;
  final bool isRequired;
  final String? helpText;
  final bool isIncomplete;
  final void Function(String, String)? onShowHelp;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isIncomplete
                      ? Colors.red
                      : StorefrontColors.textSecondary,
                ),
              ),
              if (isRequired && isIncomplete) ...[
                const SizedBox(width: 4),
                const Icon(Icons.error_outline, size: 14, color: Colors.red),
              ],
              if (helpText != null && onShowHelp != null) ...[
                const SizedBox(width: 6),
                Builder(
                  builder: (context) => GestureDetector(
                    onTap: () => onShowHelp!(label, helpText!),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color:
                            StorefrontColors.primaryGold.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.help_outline,
                        size: 12,
                        color: StorefrontColors.primaryGold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            return TextField(
              controller: controller,
              keyboardType: keyboardType,
              onChanged: onChanged,
              readOnly: onTap != null,
              onTap: onTap,
              maxLines: maxLines,
              minLines: 1,
              cursorColor: StorefrontColors.primaryGold,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: StorefrontColors.textTertiary,
                ),
                prefixIcon: prefixIcon == null
                    ? null
                    : Icon(prefixIcon, color: StorefrontColors.textTertiary),
                suffixIcon: onTap != null
                    ? const Icon(Icons.keyboard_arrow_down_rounded,
                        color: StorefrontColors.textTertiary)
                    : value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear,
                                size: 20, color: StorefrontColors.textTertiary),
                            onPressed: () {
                              controller.clear();
                              onChanged('');
                            },
                          )
                        : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: isIncomplete
                        ? Colors.red.withValues(alpha: 0.5)
                        : Colors.grey[200]!,
                    width: isIncomplete ? 1.5 : 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: isIncomplete
                        ? Colors.red.withValues(alpha: 0.5)
                        : Colors.grey[200]!,
                    width: isIncomplete ? 1.5 : 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: isIncomplete
                        ? Colors.red
                        : StorefrontColors.primaryGold,
                    width: 2,
                  ),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MultilineField extends StatelessWidget {
  const _MultilineField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.minLines = 4,
    this.isRequired = false,
    this.helpText,
    this.onShowHelp,
    this.hint,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final int minLines;
  final bool isRequired;
  final String? helpText;
  final void Function(String, String)? onShowHelp;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.textSecondary,
                ),
              ),
              if (helpText != null && onShowHelp != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => onShowHelp!(label, helpText!),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color:
                          StorefrontColors.primaryGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.help_outline,
                      size: 12,
                      color: StorefrontColors.primaryGold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            return TextField(
              controller: controller,
              onChanged: onChanged,
              minLines: minLines,
              maxLines: minLines,
              cursorColor: StorefrontColors.primaryGold,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textPrimary,
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintMaxLines: minLines,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  color: StorefrontColors.textTertiary,
                ),
                suffixIcon: value.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            size: 20, color: StorefrontColors.textTertiary),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Colors.grey[200]!,
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Colors.grey[200]!,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: StorefrontColors.primaryGold,
                    width: 2,
                  ),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SelectField extends StatelessWidget {
  const _SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.isRequired = false,
    this.helpText,
    this.isIncomplete = false,
    this.onShowHelp,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final bool isRequired;
  final String? helpText;
  final bool isIncomplete;
  final void Function(String, String)? onShowHelp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isIncomplete
                      ? Colors.red
                      : StorefrontColors.textSecondary,
                ),
              ),
              if (isRequired && isIncomplete) ...[
                const SizedBox(width: 4),
                const Icon(Icons.error_outline, size: 14, color: Colors.red),
              ],
              if (helpText != null && onShowHelp != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => onShowHelp!(label, helpText!),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color:
                          StorefrontColors.primaryGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.help_outline,
                      size: 12,
                      color: StorefrontColors.primaryGold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isIncomplete
                  ? Colors.red.withValues(alpha: 0.5)
                  : Colors.grey[200]!,
              width: isIncomplete ? 1.5 : 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.contains(value) ? value : null,
              hint: Text(
                'Sélectionner',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[400],
                ),
              ),
              isExpanded: true,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textPrimary,
              ),
              dropdownColor: Colors.white,
              icon: const Icon(
                Icons.expand_more,
                color: StorefrontColors.primaryGold,
              ),
              onChanged: onChanged,
              items: options
                  .map(
                    (o) => DropdownMenuItem<String>(
                      value: o,
                      child: Text(
                        o,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: StorefrontColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

extension _StorefrontEditProfileScreenUi on _StorefrontEditProfileScreenState {
  /// Show help dialog (DDD: presentation layer)
  void _showHelpDialog(String fieldName, String helpText) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: StorefrontColors.primaryGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.help_outline,
                color: StorefrontColors.primaryGold,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fieldName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          helpText,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: StorefrontColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Fermer',
              style: TextStyle(
                color: StorefrontColors.primaryGold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditProfileScaffold(
    BuildContext context,
    StorefrontProfileEditState state,
    StorefrontProfileEditNotifier notifier,
  ) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: StorefrontColors.backgroundLight,
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: StorefrontColors.backgroundLight,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: StorefrontColors.backgroundLight,
        body: Column(
          children: [
            _buildEditHeader(context, state, notifier),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  24,
                  12,
                  24,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.isLoaded && _profileGaps(state).isNotEmpty) ...[
                      _ProfileChecklistCard(
                        gaps: _profileGaps(state),
                        total:
                            _StorefrontEditProfileScreenState._profileItemCount,
                        onGapTap: _revealGap,
                      ),
                      const SizedBox(height: 24),
                    ],
                    KeyedSubtree(
                      key: _visualsKey,
                      child: const _SectionTitle('Visuels'),
                    ),
                    const SizedBox(height: 12),
                    _BannerEditable(
                      imageUrl: state.bannerImageUrl,
                      imageFile: _bannerImageFile,
                      onTap: () => _showImagePickerSheet(context,
                          title: 'Changer la bannière', isBanner: true),
                      onDelete: (_bannerImageFile != null ||
                              (!state.bannerImageUrl.contains('aida-public') &&
                                  state.bannerImageUrl.isNotEmpty))
                          ? () async {
                              _clearBannerFile();
                              notifier.setBannerImageUrl('');
                              // Save immediately to clear from cache
                              await notifier.save();
                              if (context.mounted) {
                                ref.invalidate(storefrontProvider);
                              }
                            }
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _ProfileEditable(
                          imageUrl: state.profileImageUrl,
                          imageFile: _profileImageFile,
                          onTap: () => _showImagePickerSheet(context,
                              title: 'Photo de profil', isBanner: false),
                          onDelete: (_profileImageFile != null ||
                                  (!state.profileImageUrl
                                          .contains('aida-public') &&
                                      state.profileImageUrl.isNotEmpty))
                              ? () async {
                                  _clearProfileFile();
                                  notifier.setProfileImageUrl('');
                                  // Save immediately to clear from cache
                                  await notifier.save();
                                  if (context.mounted) {
                                    ref.invalidate(storefrontProvider);
                                  }
                                }
                              : null,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Logo ou photo de profil',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: StorefrontColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Affiché sur votre vitrine et dans Découverte',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: StorefrontColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle('Informations générales'),
                    const SizedBox(height: 14),
                    _Field(
                      key: _nameKey,
                      label: 'Nom du commerce',
                      hint: 'Ex. Boulangerie du Centre',
                      controller: _nameCtrl,
                      onChanged: notifier.setBusinessName,
                      isRequired: true,
                      isIncomplete: _showValidation &&
                          _isFieldIncomplete(state.businessName),
                      helpText:
                          'Le nom de votre commerce est requis. Il sera visible par vos clients.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    // Type de clientèle before catégorie — it influences which
                    // catalogue / recommendations the merchant belongs to.
                    _MerchantTypeField(
                      value: state.merchantType,
                      onChanged: notifier.setMerchantType,
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _SelectField(
                      key: _categoryKey,
                      label: 'Catégorie',
                      value: _validSelectValue(
                        state.categoryTitle,
                        _mainCategoryTitles(state),
                      ),
                      options: _mainCategoryTitles(state),
                      onChanged: (title) {
                        if (title == null || title.isEmpty) return;
                        final id = _mainCategoryIdForTitle(state, title);
                        if (id == null) return;
                        _otherCategoryCtrl.clear();
                        notifier.setMainCategory(id, title);
                      },
                      isRequired: true,
                      isIncomplete: _showValidation && state.categoryId.isEmpty,
                      helpText:
                          'Sélectionnez le secteur qui correspond le mieux à votre activité. Cela aide les clients à vous trouver.',
                      onShowHelp: _showHelpDialog,
                    ),
                    if (state.categoryId.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      if (state.isOtherCategory)
                        _Field(
                          label: 'Précisez votre activité',
                          controller: _otherCategoryCtrl,
                          onChanged: notifier.setSubcategoryTitle,
                          isRequired: true,
                          isIncomplete: _showValidation &&
                              state.subcategoryTitle.trim().isEmpty,
                          helpText:
                              'Décrivez votre activité en quelques mots. Exemple : consultant SEO, atelier de restauration…',
                          onShowHelp: _showHelpDialog,
                        )
                      else
                        _SelectField(
                          label: 'Spécialité',
                          value: _validSelectValue(
                            state.subcategoryTitle,
                            _subcategoryTitles(state),
                          ),
                          options: _subcategoryTitles(state),
                          onChanged: (v) =>
                              notifier.setSubcategoryTitle(v ?? ''),
                          isRequired: true,
                          isIncomplete: _showValidation &&
                              state.subcategoryTitle.trim().isEmpty,
                          helpText:
                              'Précisez votre spécialité. Vous pourrez la modifier à tout moment.',
                          onShowHelp: _showHelpDialog,
                        ),
                    ],
                    const SizedBox(height: 14),
                    _MultilineField(
                      key: _descKey,
                      label: 'Description',
                      hint:
                          'Ex. Boulangerie artisanale au cœur de la ville : pains au levain, viennoiseries maison et gâteaux sur commande.',
                      controller: _descCtrl,
                      onChanged: notifier.setDescription,
                      minLines: 4,
                      isRequired: false,
                      helpText:
                          'Décrivez votre commerce en quelques lignes. Cette description apparaîtra sur votre vitrine.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle('Coordonnées'),
                    const SizedBox(height: 14),
                    _Field(
                      key: _phoneKey,
                      label: 'Téléphone',
                      hint: 'Ex. 06 12 34 56 78',
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.call,
                      onChanged: notifier.setPhoneNumber,
                      isRequired: true,
                      isIncomplete: _showValidation &&
                          _isFieldIncomplete(state.phoneNumber),
                      helpText:
                          'Votre numéro de téléphone est requis. Les clients pourront vous contacter directement.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      key: _emailKey,
                      label: 'Email professionnel',
                      hint: 'contact@moncommerce.fr',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                      onChanged: notifier.setEmail,
                      isRequired: true,
                      isIncomplete:
                          _showValidation && _isEmailIncomplete(state.email),
                      helpText:
                          'Adresse email professionnelle de contact. Yuztoo peut '
                          'l\'utiliser pour des communications importantes (facturation, '
                          'support). Visible sur votre vitrine.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      key: _cityKey,
                      label: 'Ville',
                      hint: 'Choisir une ville',
                      controller: _cityCtrl,
                      keyboardType: TextInputType.text,
                      prefixIcon: Icons.location_city,
                      onChanged: notifier.setCity,
                      onTap: () async {
                        final commune = await showCitySearchSheet(
                          context,
                          title: 'Ville du commerce',
                          selectedCity: _cityCtrl.text.trim(),
                        );
                        if (commune == null || !mounted) return;
                        _cityCtrl.text = commune.name;
                        notifier.setCityFromCommune(commune);
                      },
                      isRequired: true,
                      isIncomplete:
                          _showValidation && _isFieldIncomplete(state.city),
                      helpText:
                          'La ville de votre commerce. Cela permet aux clients de vous trouver facilement.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'Site web',
                      hint: 'www.moncommerce.fr (facultatif)',
                      controller: _webCtrl,
                      keyboardType: TextInputType.url,
                      prefixIcon: Icons.language,
                      onChanged: notifier.setWebsiteUrl,
                      isRequired: false,
                      helpText:
                          'Ajoutez l\'URL de votre site web si vous en avez un. Cela permet aux clients de découvrir plus d\'informations sur votre commerce.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    const _CustomLinksEntry(),
                    const SizedBox(height: 14),
                    _AddressField(
                      key: _addressKey,
                      label: 'Adresse',
                      controller: _addrCtrl,
                      onChanged: notifier.setAddress,
                      onPlaceSelected: (address) {
                        _addrCtrl.text = address;
                        notifier.setAddress(address);
                      },
                      isRequired: false,
                      helpText:
                          'Ajoutez l\'adresse physique de votre commerce. Les clients pourront vous localiser facilement.',
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _MobilityAccessibilityField(
                      value: state.mobilityAccessibility,
                      onChanged: notifier.setMobilityAccessibility,
                      onShowHelp: _showHelpDialog,
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'Bon de bienvenue (1re connexion)',
                      controller: _giftCtrl,
                      keyboardType: TextInputType.text,
                      prefixIcon: Icons.card_giftcard_rounded,
                      onChanged: notifier.setWelcomeGiftDescription,
                      isRequired: false,
                      isIncomplete: false,
                      helpText:
                          'Description du bon offert au nouveau client lors de sa première connexion à votre vitrine (ex. : "10 % de remise sur votre 1er achat"). Laisser vide pour désactiver.',
                      onShowHelp: _showHelpDialog,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle('Galerie / Actualités'),
                    const SizedBox(height: 16),
                    const _GalleryEditorSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditHeader(
    BuildContext context,
    StorefrontProfileEditState state,
    StorefrontProfileEditNotifier notifier,
  ) {
    return Container(
      color: StorefrontColors.backgroundLight,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            color: StorefrontColors.backgroundLight,
            border: Border(
              bottom: BorderSide(
                color: StorefrontColors.primaryGold.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              YBackButton(
                onPressed: () {
                  if (widget.onBack != null) {
                    widget.onBack!();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
                iconColor: StorefrontColors.primaryGold,
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'Modifier le profil',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: StorefrontColors.textPrimary,
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: state.isSaving
                    ? null
                    : () async {
                        notifier.setBusinessName(_nameCtrl.text);
                        notifier.setDescription(_descCtrl.text);
                        notifier.setPhoneNumber(_phoneCtrl.text);
                        notifier.setEmail(_emailCtrl.text);
                        notifier.setCity(_cityCtrl.text);
                        notifier.setWebsiteUrl(_webCtrl.text);
                        notifier.setAddress(_addrCtrl.text);
                        await notifier.save();
                        if (!context.mounted) return;
                        final currentState =
                            ref.read(storefrontProfileEditProvider);
                        if (currentState.errorMessage != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(currentState.errorMessage!,
                                  style:
                                      GoogleFonts.outfit(color: Colors.white)),
                              backgroundColor: Colors.red.shade700,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              duration: const Duration(seconds: 4),
                            ),
                          );
                          ref
                              .read(storefrontProfileEditProvider.notifier)
                              .clearError();
                          return;
                        }
                        ref.invalidate(storefrontProvider);
                        final missing = _profileGaps(currentState)
                            .where((g) => g.required)
                            .toList();
                        if (missing.isNotEmpty) {
                          _enableValidation();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Enregistré. Il manque encore : '
                                  '${missing.map((g) => g.label.toLowerCase()).join(', ')}',
                                  style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600)),
                              backgroundColor: StorefrontColors.navyDark,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              duration: const Duration(seconds: 4),
                            ),
                          );
                          _revealGap(missing.first);
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Profil enregistré',
                                style: GoogleFonts.outfit(
                                    color: StorefrontColors.navyDark,
                                    fontWeight: FontWeight.w600)),
                            backgroundColor: StorefrontColors.primaryGold,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                        Navigator.of(context).pop();
                      },
                child: AnimatedOpacity(
                  opacity: state.isSaving ? 0.6 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          StorefrontColors.primaryGold,
                          Color(0xFFD4AF37)
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: StorefrontColors.primaryGold
                              .withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: state.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: StorefrontColors.navyDark),
                            )
                          : Text(
                              'Enregistrer',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: StorefrontColors.navyDark,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePickerSheet(BuildContext context,
      {required String title, required bool isBanner}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 16, 24, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _PickerOption(
                  icon: Icons.photo_library,
                  label: 'Galerie',
                  onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                ),
                _PickerOption(
                  icon: Icons.camera_alt,
                  label: 'Caméra',
                  onTap: () => Navigator.of(context).pop(ImageSource.camera),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (source == null || !context.mounted) return;

    try {
      final pickedFile = await safePickImage(
        context: context,
        picker: _picker,
        source: source,
        maxWidth: isBanner ? 1200 : 800,
        maxHeight: isBanner ? 600 : 800,
        imageQuality: 85,
      );

      if (pickedFile == null || !context.mounted) return;
      final cropped = await cropImage(
        pickedFile.path,
        ratioX: isBanner ? 16 : 1,
        ratioY: isBanner ? 9 : 1,
      );
      if (context.mounted) {
        _applyPickedImage(File(cropped ?? pickedFile.path), isBanner);
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Erreur lors de la sélection de l\'image: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// Sphere picker (B2B / B2C) — sits inside the storefront edit form. Two
/// segmented chips so an existing merchant can update the persisted
/// `merchant_type` later. Same vocabulary as the onboarding wizard +
/// the Recommandations filter so the merchant sees one term across
/// every screen.
class _MobilityAccessibilityField extends StatelessWidget {
  const _MobilityAccessibilityField({
    required this.value,
    required this.onChanged,
    required this.onShowHelp,
  });

  final MobilityAccessibility value;
  final ValueChanged<MobilityAccessibility> onChanged;
  final void Function(String title, String body) onShowHelp;

  static Color _accent(MobilityAccessibility level) => switch (level) {
        MobilityAccessibility.wheelchairAccessible => const Color(0xFF2E7D32),
        MobilityAccessibility.assisted => const Color(0xFFE65100),
        MobilityAccessibility.unspecified => const Color(0xFF757575),
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Accessibilité PMR',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textTertiary,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => onShowHelp(
                'Accessibilité PMR',
                'Indiquez le niveau d\'accessibilité de votre commerce pour '
                    'les personnes à mobilité réduite. Cette information '
                    'apparaît sur votre vitrine.',
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: StorefrontColors.textTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: StorefrontColors.primaryGold.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < MobilityAccessibility.values.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: Colors.grey.withValues(alpha: 0.2),
                  ),
                _MobilityOptionRow(
                  level: MobilityAccessibility.values[i],
                  selected: value == MobilityAccessibility.values[i],
                  accent: _accent(MobilityAccessibility.values[i]),
                  onTap: () => onChanged(MobilityAccessibility.values[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MobilityOptionRow extends StatelessWidget {
  const _MobilityOptionRow({
    required this.level,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final MobilityAccessibility level;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent.withValues(alpha: 0.08) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.accessible_rounded, color: accent, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level.title,
                      style: GoogleFonts.outfit(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: StorefrontColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: StorefrontColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: accent, size: 20)
              else
                Icon(
                  Icons.circle_outlined,
                  color: Colors.grey.withValues(alpha: 0.45),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MerchantTypeField extends StatelessWidget {
  const _MerchantTypeField({
    required this.value,
    required this.onChanged,
    required this.onShowHelp,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final void Function(String title, String body) onShowHelp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Type de clientèle',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textTertiary,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => onShowHelp(
                'Type de clientèle',
                'Indiquez si vos clients principaux sont des particuliers '
                    '(B2C) ou des professionnels (B2B). Cela aide les autres '
                    'commerces à vous recommander dans la bonne sphère.',
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: StorefrontColors.textTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MerchantTypeChip(
                label: 'B2C — Particuliers',
                icon: Icons.person_rounded,
                selected: value == 'b2c',
                onTap: () => onChanged('b2c'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MerchantTypeChip(
                label: 'B2B — Pros',
                icon: Icons.business_center_rounded,
                selected: value == 'b2b',
                onTap: () => onChanged('b2b'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MerchantTypeChip extends StatelessWidget {
  const _MerchantTypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? StorefrontColors.primaryGold.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? StorefrontColors.primaryGold
                : StorefrontColors.primaryGold.withValues(alpha: 0.25),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? StorefrontColors.primaryGold
                  : StorefrontColors.textTertiary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? StorefrontColors.primaryGold
                      : StorefrontColors.textTertiary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gallery / News image editor — reads current images from [storefrontProvider]
/// and uploads/deletes directly via use cases (same pattern as hours).
class _GalleryEditorSection extends ConsumerStatefulWidget {
  const _GalleryEditorSection();

  @override
  ConsumerState<_GalleryEditorSection> createState() =>
      _GalleryEditorSectionState();
}

class _GalleryEditorSectionState extends ConsumerState<_GalleryEditorSection> {
  final _picker = ImagePicker();
  bool _isUploading = false;
  final Set<String> _deletingUrls = {};

  Future<void> _addImage(String merchantId) async {
    final picked = await safePickImage(
      context: context,
      picker: _picker,
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 86,
    );
    if (picked == null || !mounted) return;
    final cropped = await cropImage(picked.path);
    if (!mounted) return;
    setState(() => _isUploading = true);
    try {
      final result = await ref
          .read(storage_providers.uploadNewsImageProvider)
          .call(filePath: cropped ?? picked.path, merchantId: merchantId);

      final url = result.fold((_) => null, (u) => u);
      if (!mounted) return;
      if (url == null) {
        _showSnack('Échec du téléversement');
        return;
      }
      final storefront = ref.read(storefrontProvider).valueOrNull;
      final currentUrls = storefront?.newsImageUrls ?? [];
      final updatedUrls = [...currentUrls, url];
      final saveResult =
          await ref.read(merchant_providers.updateStorefrontProvider).call(
                merchantId: merchantId,
                newsImageUrls: updatedUrls,
              );
      saveResult.fold(
        (_) => _showSnack('Échec de la sauvegarde'),
        (_) => ref.invalidate(storefrontProvider),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _deleteImage(
      String merchantId, String url, List<String> currentUrls) async {
    setState(() => _deletingUrls.add(url));
    try {
      final updatedUrls = currentUrls.where((u) => u != url).toList();
      final result =
          await ref.read(merchant_providers.updateStorefrontProvider).call(
                merchantId: merchantId,
                newsImageUrls: updatedUrls,
              );
      result.fold(
        (_) => _showSnack('Impossible de supprimer l\'image'),
        (_) {
          // Best-effort Storage cleanup — derive the path from the URL segment.
          // URL format: .../o/merchants%2F{id}%2Fnews%2F{file}?...
          try {
            final uri = Uri.parse(url);
            final encoded =
                uri.pathSegments.skipWhile((s) => s != 'o').skip(1).firstOrNull;
            if (encoded != null && encoded.isNotEmpty) {
              final storagePath = Uri.decodeComponent(encoded);
              ref
                  .read(storage_providers.deleteStorageImageProvider)
                  .call(storagePath);
            }
          } catch (_) {
            // Non-fatal: Firestore is already updated.
          }
          ref.invalidate(storefrontProvider);
        },
      );
    } finally {
      if (mounted) setState(() => _deletingUrls.remove(url));
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storefront = ref.watch(storefrontProvider).valueOrNull;
    // Use the merchant id from the resolved storefront, NOT authState.user.id.
    // The linked merchant id may differ from the user's UID (e.g. when the
    // merchant account was created separately and linked later).
    final merchantId = storefront?.id ?? '';
    final urls = storefront?.newsImageUrls ?? [];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: StorefrontColors.primaryGold.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.photo_library_outlined,
                    color: StorefrontColors.primaryGold, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Photos actualité',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: StorefrontColors.textPrimary,
                  ),
                ),
              ),
              if (_isUploading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: StorefrontColors.primaryGold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Apparaissent dans la section actualité de votre boutique',
            style: TextStyle(
              fontSize: 12,
              color: StorefrontColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ...urls.map((url) => _ImageTile(
                    url: url,
                    isDeleting: _deletingUrls.contains(url),
                    onDelete: merchantId.isEmpty
                        ? null
                        : () => _deleteImage(merchantId, url, urls),
                  )),
              if (!_isUploading)
                _AddImageButton(
                  onTap:
                      merchantId.isEmpty ? null : () => _addImage(merchantId),
                ),
            ],
          ),
          if (urls.isEmpty && !_isUploading)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Aucune photo pour l\'instant. Ajoutez des images pour attirer vos clients.',
                style: TextStyle(
                  fontSize: 13,
                  color: StorefrontColors.textSecondary.withValues(alpha: 0.7),
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.url,
    required this.isDeleting,
    this.onDelete,
  });

  final String url;
  final bool isDeleting;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 90,
      height: 90,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              width: 90,
              height: 90,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Colors.grey[200],
                child: const Icon(Icons.broken_image_outlined,
                    color: StorefrontColors.textSecondary, size: 28),
              ),
            ),
          ),
          if (isDeleting)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.black.withValues(alpha: 0.4),
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  ),
                ),
              ),
            )
          else if (onDelete != null)
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddImageButton extends StatelessWidget {
  const _AddImageButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: StorefrontColors.primaryGold.withValues(alpha: 0.5),
            width: 1.5,
            strokeAlign: BorderSide.strokeAlignInside,
          ),
          color: StorefrontColors.primaryGold.withValues(alpha: 0.06),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                color: StorefrontColors.primaryGold.withValues(alpha: 0.8),
                size: 28),
            const SizedBox(height: 4),
            Text(
              'Ajouter',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.primaryGold.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomLinksEntry extends ConsumerWidget {
  const _CustomLinksEntry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantAsync =
        ref.watch(merchant_providers.currentMerchantForOwnerProvider);
    final linkCount = merchantAsync.valueOrNull?.storefrontLinks.length ?? 0;
    final subtitle = linkCount == 0
        ? 'Réservation, menu, réseaux sociaux…'
        : '$linkCount lien${linkCount > 1 ? 's' : ''} sur la vitrine';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => MerchantStorefrontLinksScreen(
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
          );
          ref.invalidate(merchant_providers.currentMerchantForOwnerProvider);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: StorefrontColors.creamLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: StorefrontColors.primaryGold.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.link_rounded,
                  color: StorefrontColors.primaryGold,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Liens personnalisés',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: StorefrontColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: StorefrontColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: StorefrontColors.textTertiary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileGap {
  const _ProfileGap(this.label, this.key, {this.required = true, this.onTap});

  final String label;
  final GlobalKey key;

  /// Optional items (photos, description, address) don't block "complete".
  final bool required;
  final VoidCallback? onTap;
}

class _ProfileChecklistCard extends StatelessWidget {
  const _ProfileChecklistCard({
    required this.gaps,
    required this.total,
    required this.onGapTap,
  });

  final List<_ProfileGap> gaps;
  final int total;
  final ValueChanged<_ProfileGap> onGapTap;

  @override
  Widget build(BuildContext context) {
    final done = (total - gaps.length).clamp(0, total);
    final progress = total == 0 ? 1.0 : done / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: StorefrontColors.navyDark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Complétez votre vitrine',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: StorefrontColors.navyDark,
                  ),
                ),
              ),
              Text(
                '$done/$total',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.primaryGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Un profil complet inspire confiance et vous rend plus visible '
            'auprès des clients proches.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: StorefrontColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(
                StorefrontColors.primaryGold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final gap in gaps)
                Material(
                  color: gap.required
                      ? StorefrontColors.navyDark.withValues(alpha: 0.06)
                      : Colors.grey[100],
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: () => onGapTap(gap),
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: gap.required
                                ? StorefrontColors.navyDark
                                : StorefrontColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            gap.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: gap.required
                                  ? StorefrontColors.navyDark
                                  : StorefrontColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
