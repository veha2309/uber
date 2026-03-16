import 'package:flutter/material.dart';
import 'package:uber/Screens/Authentication/Profile/profile_screen.dart';

class Profile extends StatelessWidget {
  const Profile({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
      },
      child: Icon(Icons.person, size: 20, color: Colors.grey),
    );
  }
}
