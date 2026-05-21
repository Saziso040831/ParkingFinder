import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'register_screen.dart';
import 'campus_selection_screen.dart';
import 'admin_dashboard_screen.dart';
import 'field_worker_dashboard_screen.dart';
import 'main_app_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  final String adminEmail = 'admin@dut4life.ac.za';
  final String adminPassword = r'$$DutAdmin01';
  
  final String fieldWorkerEmail = 'fieldworker@dut4life.ac.za';
  final String fieldWorkerPassword = r'$$DutWorker01';

  bool _isValidDUTEmail(String email) {
    final emailRegex = RegExp(r'^\d{6,8}@dut4life\.ac\.za$');
    return emailRegex.hasMatch(email);
  }

  bool _isValidDUTPassword(String password) {
    final passwordRegex = RegExp(r'^\$\$Dut\d{6}$');
    return passwordRegex.hasMatch(password);
  }

  Future<void> _navigateToDashboard(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final userType = data['userType'] as String? ?? 'student';
        
        if (userType == 'admin') {
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
              (route) => false, // Remove all previous routes
            );
          }
        } else if (userType == 'fieldworker') {
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const FieldWorkerDashboardScreen()),
              (route) => false,
            );
          }
        } else {
          if (mounted) {
            // Use pushAndRemoveUntil to clear the navigation stack
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MainAppScreen()),
              (route) => false,
            );
          }
        }
      } else {
        _showError('User data not found');
      }
    } catch (e) {
      print('Navigation error: $e');
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainAppScreen()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _login() async {
    String email = _emailController.text.trim().toLowerCase();
    String password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    if (email == adminEmail) {
      if (password != adminPassword) {
        _showError('Invalid admin credentials');
        return;
      }

      setState(() => _isLoading = true);

      try {
        UserCredential userCredential;
        try {
          userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: adminEmail,
            password: adminPassword,
          );
        } catch (e) {
          userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: adminEmail,
            password: adminPassword,
          );
          await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
            'name': 'System',
            'surname': 'Administrator',
            'email': adminEmail,
            'studentNumber': 'ADMIN001',
            'hasDisability': false,
            'userType': 'admin',
            'vehiclePlate': 'ADMIN',
            'outstandingFine': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        
        _showSuccess('Admin login successful!');
        await _navigateToDashboard(userCredential.user!.uid);
        setState(() => _isLoading = false);
      } catch (e) {
        _showError('Admin login failed: $e');
        setState(() => _isLoading = false);
      }
      return;
    }
    
    if (email == fieldWorkerEmail) {
      if (password != fieldWorkerPassword) {
        _showError('Invalid field worker credentials');
        return;
      }

      setState(() => _isLoading = true);

      try {
        UserCredential userCredential;
        try {
          userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: fieldWorkerEmail,
            password: fieldWorkerPassword,
          );
        } catch (e) {
          userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: fieldWorkerEmail,
            password: fieldWorkerPassword,
          );
          await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
            'name': 'Field',
            'surname': 'Worker',
            'email': fieldWorkerEmail,
            'studentNumber': 'WORKER001',
            'hasDisability': false,
            'userType': 'fieldworker',
            'vehiclePlate': 'FIELD',
            'outstandingFine': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        
        _showSuccess('Field worker login successful!');
        await _navigateToDashboard(userCredential.user!.uid);
        setState(() => _isLoading = false);
      } catch (e) {
        _showError('Field worker login failed: $e');
        setState(() => _isLoading = false);
      }
      return;
    }

    if (!_isValidDUTEmail(email)) {
      _showError('Please use a valid DUT email (e.g., 22278444@dut4life.ac.za)');
      return;
    }

    if (!_isValidDUTPassword(password)) {
      _showError(r'Invalid password format. Use: $$DutYYMMDD (e.g., $$Dut240831)');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      _showSuccess('Login successful!');
      await _navigateToDashboard(userCredential.user!.uid);
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showError('No account found with this email. Please register first.');
      } else if (e.code == 'wrong-password') {
        _showError('Incorrect password');
      } else if (e.code == 'invalid-email') {
        _showError('Invalid email format');
      } else {
        _showError(e.message ?? 'Login failed');
      }
    } catch (e) {
      _showError('Something went wrong: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim().toLowerCase();
    
    if (email.isEmpty) {
      _showError('Please enter your email address');
      return;
    }
    
    if (!_isValidDUTEmail(email) && email != adminEmail && email != fieldWorkerEmail) {
      _showError('Please use a valid DUT email format');
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showSuccess('Password reset email sent! Check your inbox.');
    } catch (e) {
      _showError('Failed to send reset email: $e');
    } finally {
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.local_parking, size: 60, color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'ParkEase',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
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
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'DUT Email',
                              hintText: 'studentnumber@dut4life.ac.za',
                              prefixIcon: Icon(Icons.email),
                              border: OutlineInputBorder(),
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
                                    'Use your DUT email (e.g., 22278444@dut4life.ac.za)',
                                    style: TextStyle(fontSize: 12, color: Colors.blue),
                                  ),
                                ),
                              ],
                            ),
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
                                    r'Password format: $$DutYYMMDD (e.g., $$Dut240831)',
                                    style: TextStyle(fontSize: 12, color: Colors.orange),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _resetPassword,
                              child: const Text('Forgot Password?'),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : ElevatedButton(
                                  onPressed: _login,
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(double.infinity, 50),
                                    backgroundColor: Colors.blue,
                                  ),
                                  child: const Text('Login', style: TextStyle(fontSize: 16)),
                                ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Don't have an account?"),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (context) => const RegisterScreen()),
                                  );
                                },
                                child: const Text('Register'),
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
      ),
    );
  }
}