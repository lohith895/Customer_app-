import 'package:flutter/material.dart';

class CartConflictModal extends StatelessWidget {
  final String existingStoreName;
  final String newStoreName;
  final VoidCallback onReset;
  final bool isResetting;

  const CartConflictModal({
    super.key,
    required this.existingStoreName,
    required this.newStoreName,
    required this.onReset,
    this.isResetting = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 60, width: 60,
            decoration: BoxDecoration(color: Colors.amber.shade50, shape: BoxShape.circle),
            child: Icon(Icons.warning_amber_rounded, size: 30, color: Colors.amber.shade700),
          ),
          const SizedBox(height: 20),
          const Text("Replace Cart Items?", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          Text(
            "Your cart has items from \"$existingStoreName\". Replace with items from \"$newStoreName\"?",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: TextButton(
                onPressed: isResetting ? null : () => Navigator.pop(context),
                child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
              )),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton(
                onPressed: isResetting ? null : onReset,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: isResetting 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Reset", style: TextStyle(color: Colors.white)),
              )),
            ],
          )
        ],
      ),
    );
  }
}
