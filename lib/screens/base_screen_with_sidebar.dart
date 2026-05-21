import 'package:flutter/material.dart';
import '../widgets/user_sidebar.dart';

class BaseScreenWithSidebar extends StatelessWidget {
  final Widget child;
  final String title;

  const BaseScreenWithSidebar({
    super.key,
    required this.child,
    this.title = 'ParkEase',
  });

  @override
  Widget build(BuildContext context) {
    return UserSidebar(
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
        ),
        body: child,
      ),
    );
  }
}