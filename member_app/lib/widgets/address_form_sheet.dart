import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/address_service.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import '../utils/validators.dart';

class AddressFormSheet extends StatefulWidget {
  final Map<String, dynamic>? editItem;

  const AddressFormSheet({super.key, this.editItem});

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    Map<String, dynamic>? editItem,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddressFormSheet(editItem: editItem),
    );
  }

  @override
  State<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<AddressFormSheet> {
  static const _states = [
    'Johor', 'Kedah', 'Kelantan', 'Melaka', 'Negeri Sembilan', 'Pahang',
    'Penang', 'Perak', 'Perlis', 'Sabah', 'Sarawak', 'Selangor', 'Terengganu',
    'Kuala Lumpur', 'Putrajaya', 'Labuan',
  ];
  static const Map<String, List<String>> _citiesByState = {
    'Johor': ['Johor Bahru', 'Batu Pahat', 'Muar', 'Kluang', 'Kulai', 'Segamat'],
    'Kedah': ['Alor Setar', 'Sungai Petani', 'Kulim', 'Langkawi'],
    'Kelantan': ['Kota Bharu', 'Pasir Mas', 'Tanah Merah'],
    'Melaka': ['Melaka City', 'Alor Gajah', 'Jasin'],
    'Negeri Sembilan': ['Seremban', 'Port Dickson', 'Nilai'],
    'Pahang': ['Kuantan', 'Temerloh', 'Bentong', 'Cameron Highlands'],
    'Penang': ['George Town', 'Butterworth', 'Bukit Mertajam', 'Bayan Lepas'],
    'Perak': ['Ipoh', 'Taiping', 'Manjung', 'Teluk Intan'],
    'Perlis': ['Kangar', 'Arau', 'Padang Besar'],
    'Sabah': ['Kota Kinabalu', 'Sandakan', 'Tawau', 'Lahad Datu'],
    'Sarawak': ['Kuching', 'Miri', 'Sibu', 'Bintulu'],
    'Selangor': ['Shah Alam', 'Petaling Jaya', 'Klang', 'Subang Jaya', 'Cyberjaya', 'Kajang'],
    'Terengganu': ['Kuala Terengganu', 'Kemaman', 'Dungun'],
    'Kuala Lumpur': ['Kuala Lumpur'],
    'Putrajaya': ['Putrajaya'],
    'Labuan': ['Labuan'],
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController labelCtrl;
  late final TextEditingController recipientCtrl;
  late final TextEditingController phoneCtrl;
  late final TextEditingController addressLineCtrl;
  late final TextEditingController cityCtrl;
  late final TextEditingController stateCtrl;
  late final TextEditingController postcodeCtrl;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    labelCtrl = TextEditingController(text: widget.editItem?['label'] ?? '');
    recipientCtrl = TextEditingController(text: widget.editItem?['recipient_name'] ?? '');
    phoneCtrl = TextEditingController(text: AppValidators.normalizeMalaysiaPhone(widget.editItem?['phone']?.toString()));
    cityCtrl = TextEditingController(text: widget.editItem?['city'] ?? '');
    stateCtrl = TextEditingController(text: widget.editItem?['state'] ?? '');
    final initialLine = widget.editItem?['address_line'] ?? widget.editItem?['street'] ?? '';
    addressLineCtrl = TextEditingController(text: initialLine);
    postcodeCtrl = TextEditingController(text: widget.editItem?['postcode'] ?? '');
  }

  Future<String?> _chooseOption(String title, List<String> options, String selected) {
    final surface = AppTheme.card(context);
    final foreground = surface.computeLuminance() < 0.35
        ? Colors.white
        : const Color(0xFF191919);
    final accent = AppTheme.accent(context);

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: surface,
      barrierColor: Colors.black.withOpacity(0.48),
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => Theme(
        data: Theme.of(context).copyWith(
          scaffoldBackgroundColor: surface,
          canvasColor: surface,
          bottomSheetTheme: Theme.of(context).bottomSheetTheme.copyWith(
            backgroundColor: surface,
            surfaceTintColor: Colors.transparent,
          ),
          colorScheme: Theme.of(context).colorScheme.copyWith(
            brightness: surface.computeLuminance() < 0.35 ? Brightness.dark : Brightness.light,
            surface: surface,
            onSurface: foreground,
            surfaceTint: Colors.transparent,
          ),
        ),
        child: Material(
          color: surface,
          child: SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.55,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: options.length,
                      itemBuilder: (_, index) {
                        final option = options[index];
                        final isSelected = option == selected;
                        return ListTile(
                          dense: true,
                          selected: isSelected,
                          selectedTileColor: accent.withOpacity(0.16),
                          title: Text(
                            option,
                            style: TextStyle(
                              color: foreground,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                          trailing: isSelected ? Icon(Icons.check, color: accent) : null,
                          onTap: () => Navigator.pop(sheetContext, option),
                        );
                      },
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

  @override
  void dispose() {
    labelCtrl.dispose();
    recipientCtrl.dispose();
    phoneCtrl.dispose();
    addressLineCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    postcodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the validation errors below.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final addressLine = addressLineCtrl.text.trim();
    final postcode = postcodeCtrl.text.trim();

    setState(() {
      _isSaving = true;
    });

    final addressService = Provider.of<AddressService>(context, listen: false);
    Map<String, dynamic> res;

    if (widget.editItem != null) {
      final id = widget.editItem!['id'].toString();
      res = await addressService.updateAddress(
        id,
        label: labelCtrl.text.trim(),
        recipientName: recipientCtrl.text.trim(),
        phone: '+60${phoneCtrl.text.trim()}',
        addressLine: addressLine,
        city: cityCtrl.text.trim(),
        state: stateCtrl.text.trim(),
        postcode: postcode,
      );
    } else {
      res = await addressService.addAddress(
        label: labelCtrl.text.trim(),
        recipientName: recipientCtrl.text.trim(),
        phone: '+60${phoneCtrl.text.trim()}',
        addressLine: addressLine,
        city: cityCtrl.text.trim(),
        state: stateCtrl.text.trim(),
        postcode: postcode,
      );
    }

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (res['success'] == true) {
      TopToast.show(
        context,
        widget.editItem == null ? 'Address added successfully!' : 'Address updated successfully!',
        type: ToastType.success,
      );
      Navigator.pop(context, res['data'] as Map<String, dynamic>?);
    } else {
      final rawMessage = res['message']?.toString() ?? 'Failed to save address';
      final msg = rawMessage == AddressService.addressSchemaUpdateRequired
          ? context.l10n.addressSchemaUpdateRequired
          : rawMessage;
      setState(() {
        _errorMessage = msg;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.editItem != null;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[600],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? context.l10n.editAddress : context.l10n.addAddress,
                    style: TextStyle(
                      color: AppTheme.borderColor(context),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Quick label suggestions
              Text(
                '${context.l10n.label} (${context.l10n.optional})',
                style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  context.l10n.addressHomeLabel,
                  context.l10n.addressOfficeLabel,
                  context.l10n.addressApartmentLabel,
                  context.l10n.addressOtherLabel,
                ].asMap().entries.map((entry) {
                  final lbl = ['Home', 'Office', 'Apartment', 'Other'][entry.key];
                  final selected = labelCtrl.text.trim().toLowerCase() == lbl.toLowerCase();
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: selected,
                    selectedColor: AppTheme.borderColor(context),
                    backgroundColor: AppTheme.bg(context),
                    labelStyle: TextStyle(
                      color: selected ? Theme.of(context).colorScheme.onPrimary : AppTheme.text(context),
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      setState(() {
                        labelCtrl.text = val ? lbl : '';
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Label Input Field
              TextFormField(
                controller: labelCtrl,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  hintText: context.l10n.customAddressLabelHint,
                  hintStyle: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                  filled: true,
                  fillColor: AppTheme.bg(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text('${context.l10n.recipientName} *', style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              TextFormField(
                controller: recipientCtrl,
                validator: (value) => (value == null || value.trim().isEmpty) ? context.l10n.recipientNameRequired : null,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(labelText: context.l10n.fullName, filled: true, fillColor: AppTheme.bg(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 16),
              Text('${context.l10n.phoneNumber} *', style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                validator: (value) => AppValidators.isValidMalaysiaPhone(value) ? null : context.l10n.malaysiaPhoneInvalid,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  labelText: context.l10n.contactNumber,
                  prefixText: '+60 ',
                  filled: true,
                  fillColor: AppTheme.card(context),
                ),
              ),
              const SizedBox(height: 16),

              // Address Line Input Field
              Text(
                '${context.l10n.addressLine} *',
                style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: addressLineCtrl,
                maxLines: 3,
                validator: AppValidators.validateAddressLine,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  hintText: context.l10n.streetAddressHint,
                  hintStyle: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                  errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  filled: true,
                  fillColor: AppTheme.bg(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text('${context.l10n.state} *', style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              TextFormField(
                key: ValueKey('state-${stateCtrl.text}'),
                readOnly: true,
                controller: stateCtrl,
                validator: (value) => (value == null || value.trim().isEmpty) ? context.l10n.stateRequired : null,
                onTap: () async {
                  final value = await _chooseOption(context.l10n.chooseState, _states, stateCtrl.text);
                  if (value != null && mounted) setState(() {
                    if (value != stateCtrl.text) cityCtrl.clear();
                    stateCtrl.text = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: context.l10n.chooseState,
                  filled: true,
                  fillColor: AppTheme.bg(context),
                  prefixIcon: const Icon(Icons.map_outlined),
                  suffixIcon: const Icon(Icons.expand_more),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              Text('${context.l10n.city} *', style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              TextFormField(
                key: ValueKey('city-${stateCtrl.text}-${cityCtrl.text}'),
                readOnly: true,
                controller: cityCtrl,
                validator: (value) => (value == null || value.trim().isEmpty) ? context.l10n.cityRequired : null,
                onTap: stateCtrl.text.isEmpty ? null : () async {
                  final choices = [
                    ...(_citiesByState[stateCtrl.text] ?? const <String>[]),
                    if (cityCtrl.text.isNotEmpty && !(_citiesByState[stateCtrl.text] ?? const <String>[]).contains(cityCtrl.text)) cityCtrl.text,
                  ];
                  final value = await _chooseOption(context.l10n.chooseCity, choices, cityCtrl.text);
                  if (value != null && mounted) setState(() => cityCtrl.text = value);
                },
                decoration: InputDecoration(
                  hintText: stateCtrl.text.isEmpty ? context.l10n.selectStateFirst : context.l10n.chooseCity,
                  filled: true,
                  fillColor: AppTheme.bg(context),
                  prefixIcon: const Icon(Icons.location_city_outlined),
                  suffixIcon: const Icon(Icons.expand_more),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Postcode Input Field
              Text(
                '${context.l10n.postcode} * (5 ${context.l10n.digits})',
                style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: postcodeCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                validator: AppValidators.validatePostcode,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  hintText: context.l10n.postcodeExample,
                  hintStyle: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                  counterText: '',
                  errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  filled: true,
                  fillColor: AppTheme.bg(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: _isSaving ? null : _submitForm,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                        )
                      : Text(
                          isEdit ? context.l10n.saveChanges : context.l10n.saveAddress,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}