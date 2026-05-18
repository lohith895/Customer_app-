import 'package:flutter/material.dart';

class LocationModal extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onAllow;

  const LocationModal({
    super.key,
    required this.isLoading,
    required this.onAllow,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Allow Location"),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: onAllow,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Text("Allow"),
            )
          ],
        ),
      ),
    );
  }
}
