import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/campus.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  bool _isLoading = true;
  final Map<String, dynamic> _analyticsData = {};
  List<Map<String, dynamic>> _campusStats = [];

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    setState(() => _isLoading = true);
    
    try {
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('sessions')
          .where('status', isEqualTo: 'active')
          .get();
      
      final slotsSnapshot = await FirebaseFirestore.instance
          .collection('parking_slots')
          .get();
      
      final campuses = Campus.getAllCampuses();
      final campusStats = <Map<String, dynamic>>[];
      
      for (var campus in campuses) {
        final campusSlots = slotsSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['campus'] == campus.displayName;
        }).toList();
        
        final totalSlots = campusSlots.length;
        final takenSlots = campusSlots.where((doc) {
          final data = doc.data();
          return data['status'] == '1';
        }).length;
        final availableSlots = campusSlots.where((doc) {
          final data = doc.data();
          return data['status'] == '0';
        }).length;
        final closedSlots = campusSlots.where((doc) {
          final data = doc.data();
          return data['isClosed'] == true;
        }).length;
        
        campusStats.add({
          'name': campus.displayName,
          'code': campus.code,
          'total': totalSlots,
          'taken': takenSlots,
          'available': availableSlots,
          'closed': closedSlots,
          'occupancy': totalSlots > 0 ? (takenSlots / totalSlots) * 100 : 0,
        });
      }
      
      setState(() {
        _campusStats = campusStats;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading analytics: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Analytics'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAnalyticsData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Colors.purple, Colors.deepPurple]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, size: 32, color: Colors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('AI-Powered Insights', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                              Text('Real-time parking analytics', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Campus Cards Grid
                  const Text('Campus Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: _campusStats.length,
                    itemBuilder: (context, index) {
                      final campus = _campusStats[index];
                      final occupancy = campus['occupancy'];
                      Color occupancyColor = occupancy > 70 ? Colors.red : occupancy > 40 ? Colors.orange : Colors.green;
                      
                      return Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(campus['code'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  const Spacer(),
                                  Text('${campus['available']} avail', style: const TextStyle(fontSize: 10, color: Colors.green)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(campus['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: occupancy / 100,
                                backgroundColor: Colors.grey.shade200,
                                color: occupancyColor,
                                minHeight: 8,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${campus['taken']}/${campus['total']}', style: TextStyle(fontSize: 12, color: occupancyColor)),
                                  Text('${occupancy.toStringAsFixed(0)}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: occupancyColor)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Bar Chart
                  const Text('Occupancy by Campus', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8)],
                    ),
                    child: SizedBox(
                      height: 200,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: _campusStats.map((campus) {
                          final occupancy = campus['occupancy'];
                          final height = (occupancy / 100) * 150;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  height: height,
                                  width: 40,
                                  decoration: BoxDecoration(
                                    color: occupancy > 70 ? Colors.red : occupancy > 40 ? Colors.orange : Colors.green,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(campus['code'], style: const TextStyle(fontSize: 10)),
                                Text('${occupancy.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 10)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Summary Stats
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildSummaryItem('Total Slots', _campusStats.fold(0, (sum, c) => sum + (c['total'] as int)).toString(), Colors.blue),
                            _buildSummaryItem('Occupied', _campusStats.fold(0, (sum, c) => sum + (c['taken'] as int)).toString(), Colors.red),
                            _buildSummaryItem('Available', _campusStats.fold(0, (sum, c) => sum + (c['available'] as int)).toString(), Colors.green),
                            _buildSummaryItem('Closed', _campusStats.fold(0, (sum, c) => sum + (c['closed'] as int)).toString(), Colors.grey),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}