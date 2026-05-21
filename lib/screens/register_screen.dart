import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _vehiclePlateController = TextEditingController();
  String _selectedUserType = 'student';
  bool _hasDisability = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  // DUT Email Validation
  bool _isValidDUTEmail(String email) {
    final emailRegex = RegExp(r'^\d{6,8}@dut4life\.ac\.za$');
    return emailRegex.hasMatch(email);
  }

  // Password Validation: $$DutYYMMDD format
  bool _isValidDUTPassword(String password) {
    final passwordRegex = RegExp(r'^\$\$Dut\d{6}$');
    return passwordRegex.hasMatch(password);
  }

  Future<void> _register() async {
    if (_nameController.text.trim().isEmpty ||
        _surnameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty ||
        _vehiclePlateController.text.trim().isEmpty) {
      _showError('Please fill in all fields');
      return;
    }

    // Validate DUT Email
    final email = _emailController.text.trim().toLowerCase();
    if (!_isValidDUTEmail(email)) {
      _showError('Please use a valid DUT email (e.g., 22278444@dut4life.ac.za)');
      return;
    }

    // Validate Password Format
    final password = _passwordController.text;
    if (!_isValidDUTPassword(password)) {
      _showError(r'Password must be in format: $$DutYYMMDD (e.g., $$Dut240831)');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
      
      await userCredential.user?.updateDisplayName(
        '${_nameController.text.trim()} ${_surnameController.text.trim()}'
      );
      
      // Extract student number from email
      final studentNumber = email.split('@')[0];
      
      String userType = _selectedUserType;
      if (_hasDisability) {
        userType = 'disabled';
      }
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'name': _nameController.text.trim(),
            'surname': _surnameController.text.trim(),
            'email': email,
            'studentNumber': studentNumber,
            'hasDisability': _hasDisability,
            'userType': userType,
            'vehiclePlate': _vehiclePlateController.text.trim().toUpperCase(),
            'outstandingFine': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
      
      _showSuccess('Account created successfully! You can now login.');
      
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      });
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _showError('Email already in use');
      } else if (e.code == 'weak-password') {
        _showError('Password is too weak');
      } else {
        _showError(e.message ?? 'Registration failed');
      }
      setState(() => _isLoading = false);
    } catch (e) {
      _showError('Something went wrong');
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A237E), Color(0xFF0D47A1), Color(0xFF42A5F5)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_add, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Create Account',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 40),
                
                Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'First Name',
                            prefixIcon: Icon(Icons.person),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _surnameController,
                          decoration: const InputDecoration(
                            labelText: 'Surname',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'DUT Email',
                            hintText: 'studentnumber@dut4life.ac.za',
                            prefixIcon: Icon(Icons.email),
                            border: OutlineInputBorder(),
                            helperText: 'Use your DUT email address',
                            helperStyle: TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info, size: 16, color: Colors.blue),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Example: 22278444@dut4life.ac.za',
                                  style: TextStyle(fontSize: 12, color: Colors.blue),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _vehiclePlateController,
                          decoration: const InputDecoration(
                            labelText: 'Vehicle Number Plate',
                            prefixIcon: Icon(Icons.directions_car),
                            border: OutlineInputBorder(),
                            helperText: 'e.g., ABC123GP',
                          ),
                          textCapitalization: TextCapitalization.characters,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            border: const OutlineInputBorder(),
                            helperText: r'Format: $$DutYYMMDD',
                            helperStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info, size: 16, color: Colors.orange),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r'Password must be in format: $$DutYYMMDD (e.g., $$Dut240831)',
                                  style: TextStyle(fontSize: 12, color: Colors.orange),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        const Text('Register as:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: RadioListTile(
                                title: const Text('Student'),
                                value: 'student',
                                groupValue: _selectedUserType,
                                onChanged: (value) => setState(() => _selectedUserType = value.toString()),
                                activeColor: Colors.blue,
                              ),
                            ),
                            Expanded(
                              child: RadioListTile(
                                title: const Text('Staff'),
                                value: 'staff',
                                groupValue: _selectedUserType,
                                onChanged: (value) => setState(() => _selectedUserType = value.toString()),
                                activeColor: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 8),
                        
                        Row(
                          children: [
                            Checkbox(
                              value: _hasDisability,
                              onChanged: (value) => setState(() => _hasDisability = value ?? false),
                            ),
                            const Text('I have a disability (access to disabled parking slots)'),
                          ],
                        ),
                        
                        const SizedBox(height: 24),
                        
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                onPressed: _register,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 50),
                                  backgroundColor: Colors.green,
                                ),
                                child: const Text('Register', style: TextStyle(fontSize: 16)),
                              ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("Already have an account?"),
                            TextButton(
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                                );
                              },
                              child: const Text('Login'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}