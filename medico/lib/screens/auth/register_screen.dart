import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import 'pending_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _rollCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  Future<void> _register() async {
    if (_nameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Please fill all required fields');
      return;
    }
    if (_passwordCtrl.text.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters');
      return;
    }

    setState(() { _loading = true; _error = null; });

    try {
      final auth = context.read<AuthService>();
      final err = await auth.register(
        _nameCtrl.text.trim(),
        _emailCtrl.text.trim(),
        _rollCtrl.text.trim(),
        _passwordCtrl.text,
      );

      if (!mounted) return;

      if (err != null) {
        setState(() { _error = err; _loading = false; });
      } else {
        // Check if admin (auto-approved)
        final approved = await auth.isApproved();
        if (!mounted) return;

        setState(() => _loading = false);

        if (approved) {
          // Admin goes directly to home
          Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const PendingScreen()),
            (_) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = 'Registration failed: $e'; _loading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  width: 70, height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.3), width: 2),
                  ),
                  child: const Icon(Icons.person_add_rounded, size: 36, color: Color(0xFF00E676)),
                ),
              ),
              const SizedBox(height: 24),
              const Center(child: Text('Create Account', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold))),
              const SizedBox(height: 8),
              Center(child: Text('Register to access medical flowcharts', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14))),
              const SizedBox(height: 36),

              const Text('Full Name *', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'Dr. John Doe', prefixIcon: Icon(Icons.person_outline, size: 20))),
              const SizedBox(height: 20),

              const Text('Email Address *', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'student@med.edu', prefixIcon: Icon(Icons.email_outlined, size: 20))),
              const SizedBox(height: 20),

              const Text('MBBS Roll Number', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(controller: _rollCtrl, decoration: const InputDecoration(hintText: 'MBBS-2024-XXXX (optional)', prefixIcon: Icon(Icons.badge_outlined, size: 20))),
              const SizedBox(height: 20),

              const Text('Password *', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Min 6 characters',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF5350).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFEF5350).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFEF5350), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFFEF5350), fontSize: 13))),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _loading ? null : _register,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676), foregroundColor: Colors.black),
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Register'),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
