import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _commentsController = TextEditingController();
  int _rating1 = 3; // How was your parking experience?
  int _rating2 = 3; // Was the slot easy to find?
  int _rating3 = 3; // How was the overall service?
  bool _isSubmitting = false;
  
  final List<String> _questions = [
    'How was your parking experience?',
    'Was the slot easy to find?',
    'How was the overall service?',
  ];

  Future<void> _submitFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    setState(() => _isSubmitting = true);
    
    try {
      await FirebaseFirestore.instance.collection('feedback').add({
        'userId': user.uid,
        'userEmail': user.email,
        'userName': user.displayName ?? user.email?.split('@')[0],
        'rating1': _rating1,
        'rating2': _rating2,
        'rating3': _rating3,
        'averageRating': (_rating1 + _rating2 + _rating3) / 3,
        'comments': _commentsController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you for your feedback!'), backgroundColor: Colors.green),
      );
      
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
    
    setState(() => _isSubmitting = false);
  }

  Widget _buildRatingRow(String question, int rating, Function(int) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (index) {
            return IconButton(
              icon: Icon(
                index < rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 30,
              ),
              onPressed: () => onChanged(index + 1),
            );
          }),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rate Your Parking Experience'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.feedback, size: 60, color: Colors.blue),
            const SizedBox(height: 16),
            const Text(
              'Help us improve',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your feedback helps us serve you better',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 30),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildRatingRow(_questions[0], _rating1, (val) => setState(() => _rating1 = val)),
                    _buildRatingRow(_questions[1], _rating2, (val) => setState(() => _rating2 = val)),
                    _buildRatingRow(_questions[2], _rating3, (val) => setState(() => _rating3 = val)),
                    const Divider(),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _commentsController,
                      decoration: const InputDecoration(
                        labelText: 'Additional Comments (Optional)',
                        hintText: 'Tell us more about your experience...',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: _isSubmitting
                          ? const Center(child: CircularProgressIndicator())
                          : ElevatedButton(
                              onPressed: _submitFeedback,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text('Submit Feedback', style: TextStyle(fontSize: 16)),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}