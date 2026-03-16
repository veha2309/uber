import 'package:flutter/material.dart';
import 'package:uber/GlobalComponents/bottom_app_bar.dart';
import 'package:uber/GlobalComponents/profile.dart';
import 'package:uber/GlobalComponents/search_bar.dart';
import 'package:uber/GlobalComponents/uber_app_bar.dart';
import 'package:uber/Screens/MapScreen/map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: UberBottomAppBar(),
      appBar: UberAppBar(actions: [
        const ToMap(),
        const Profile()
      ],),
      body: Column(
        children: [
          UberSearchBar(),
          Center(child: Text("Home Screen")),
        ],
      ),
    );
  }
}

class ToMap extends StatelessWidget {
  const ToMap({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MapScreen()),
      ),
      child: Icon(Icons.map, size: 20, color: Colors.green),
    );
  }
}
