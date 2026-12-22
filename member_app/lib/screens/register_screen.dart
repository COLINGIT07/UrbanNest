import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import '../utils/password_policy.dart';
import '../widgets/password_requirements.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  DateTime? _selectedDob;
  bool _obscure = true;
  bool _obscureConfirm = true;
  String? _error;

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1930),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.borderColor(context),
              onPrimary: Colors.black,
              surface: AppTheme.card(context),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDob = picked);
    }
  }

  Future<void> _register() async {
    setState(() => _error = null);
    if (_nameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty || _confirmPassCtrl.text.isEmpty) {
      TopToast.show(context, 'Please fill in all required fields.', type: ToastType.warning);
      return;
    }
    final phone = _phoneCtrl.text.trim();
    if (phone.isNotEmpty && !RegExp(r'^[1-9][0-9]{8,9}$').hasMatch(phone)) {
      TopToast.show(context, context.l10n.malaysiaPhoneInvalid, type: ToastType.warning);
      return;
    }
    if (!PasswordPolicy.isValid(_passCtrl.text)) {
      TopToast.show(context, context.l10n.passwordRequirementsError, type: ToastType.warning);
      return;
    }

    if (_passCtrl.text != _confirmPassCtrl.text) {
      TopToast.show(context, 'Passwords do not match. Please check again.', type: ToastType.error);
      setState(() => _error = 'Passwords do not match');
      return;
    }

    final auth = Provider.of<AuthService>(context, listen: false);
    final result = await auth.register(
      _nameCtrl.text.trim(),
      _emailCtrl.text.trim(),
      _passCtrl.text,
      phone: phone.isEmpty ? null : '+60$phone',
      dob: _selectedDob,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      if (result['signedIn'] == true) {
        TopToast.show(context, 'Account created! Welcome to UrbanNest Rewards Club.', type: ToastType.success);
        goHome(context, 'member', _emailCtrl.text.trim());
      } else {
        final message = result['message']?.toString() ??
            'Account created. Check your email to confirm your account.';
        TopToast.show(context, message, type: ToastType.success);
        Navigator.of(context).pop();
      }
    } else {
      setState(() => _error = result['message']);
      TopToast.show(context, result['message'] ?? 'Registration failed', type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(context.l10n.signUp, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.signUp, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 6),
            Text(context.l10n.appTitle, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
            const SizedBox(height: 28),

            // Name
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.fullName,
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.person_outline, color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // Email
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.email,
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.email_outlined, color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // Phone
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.phoneNumber,
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.borderColor(context)),
                prefixText: '+60 ',
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // Date of Birth Field
            GestureDetector(
              onTap: _pickDob,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cake_outlined, color: AppTheme.borderColor(context)),
                    const SizedBox(width: 12),
                    Text(
                      _selectedDob != null
                          ? '${context.l10n.dateOfBirth}: ${_selectedDob!.day}/${_selectedDob!.month}/${_selectedDob!.year}'
                          : context.l10n.dateOfBirth,
                      style: TextStyle(
                        color: _selectedDob != null ? Colors.white : Colors.grey[400],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Password
            TextField(
              controller: _passCtrl,
              obscureText: _obscure,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.password,
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.lock_outline, color: AppTheme.borderColor(context)),
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            PasswordRequirements(password: _passCtrl.text),
            const SizedBox(height: 16),

            // Confirm Password
            TextField(
              controller: _confirmPassCtrl,
              obscureText: _obscureConfirm,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.confirmPassword,
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.lock_reset_outlined, color: AppTheme.borderColor(context)),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),

            if (_error != null) ...[
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
              const SizedBox(height: 16),
            ],

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: auth.isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.borderColor(context),
                  foregroundColor: AppTheme.onAccent(context),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                ),
                child: auth.isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text(context.l10n.signUp, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}