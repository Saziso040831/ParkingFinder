import 'package:flutter/material.dart';
import '../widgets/user_sidebar.dart';
import 'campus_selection_screen.dart';

class MainAppScreen extends StatelessWidget {
  const MainAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserSidebar(child: CampusSelectionScreen());
  }
}