import 'package:flutter/material.dart';

class StoreClosedModal extends StatelessWidget {
  final String storeName;
  final VoidCallback onConfirm;
  final bool isAdding;

  const StoreClosedModal({
    super.key,
    required this.storeName,
    required this.onConfirm,
    this.isAdding = false,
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
            decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle),
            child: Icon(Icons.access_time_rounded, size: 30, color: Colors.orange.shade700),
          ),
          const SizedBox(height: 20),
          const Text("Store Currently Closed", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          Text(
            "\"$storeName\" is currently closed. Your order will be processed when the store opens.",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.5),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: TextButton(
                onPressed: isAdding ? null : () => Navigator.pop(context),
                child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
              )),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton(
                onPressed: isAdding ? null : () {
                  onConfirm();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: isAdding 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Add to Cart", style: TextStyle(color: Colors.white)),
              )),
            ],
          )
        ],
      ),
    );
  }
}
