import 'package:flutter/material.dart';

class LoginPromptPopup extends StatelessWidget {
  const LoginPromptPopup({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      color: Colors.orange,
      child: const Center(
        child: Text("Login Required"),
      ),
    );
  }
}
