import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../context/auth_context.dart';
import '../api/api.dart';

class MobileSuggestProductsPage extends StatefulWidget {
  static const String routeName = '/account/suggest-products';
  const MobileSuggestProductsPage({super.key});

  @override
  State<MobileSuggestProductsPage> createState() => _MobileSuggestProductsPageState();
}

class _MobileSuggestProductsPageState extends State<MobileSuggestProductsPage> {
  final TextEditingController _detailsController = TextEditingController();
  bool _isSubmitting = false;
  static const int maxLength = 500;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final comments = _detailsController.text.trim();
    if (comments.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter the product details");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final authCtx = context.read<AuthContext>();
      final user = authCtx.user;

      final body = {
        "name": user?['username'] ?? "",
        "email": user?['email'] ?? "",
        "category": "Suggest Products",
        "comments": comments,
        "images": [],
      };

      final res = await Api.post('/api/feedback', body);

      if (res != null && res['success'] == true) {
        Fluttertoast.showToast(msg: "Product suggestion sent successfully");
        _detailsController.clear();
      } else {
        Fluttertoast.showToast(msg: res?['message'] ?? "Failed to send request");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to send request: $e");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFECE9F1)),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, size: 16, color: Color(0xFF64748B)),
              ),
            ),
          ),
        ),
        title: const Text(
          "Suggest Products",
          style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFECE9F1), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                "Suggest Products",
                style: TextStyle(
                  color: Color(0xFF1F1636),
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.96,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "Didn't find what you are looking for? Please suggest the products",
                style: TextStyle(color: Color(0xFF64748B), fontSize: 16, height: 1.7),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _detailsController,
                maxLines: 8,
                maxLength: maxLength,
                onChanged: (v) => setState(() {}),
                decoration: InputDecoration(
                  hintText: "Enter details here...",
                  hintStyle: const TextStyle(color: Color(0xFFC9C5D1)),
                  filled: true,
                  fillColor: const Color(0xFFF5F2F7),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Color(0xFFECE9F1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Color(0xFFECE9F1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Color(0xFFFF6A00)),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                  counterText: "",
                ),
                style: const TextStyle(color: Color(0xFF1E293B), fontSize: 15),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  "${maxLength - _detailsController.text.length} characters left",
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6A00),
                    disabledBackgroundColor: const Color(0xFFFF6A00).withValues(alpha: 0.7),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    elevation: 12,
                    shadowColor: const Color(0xFFFF6A00).withValues(alpha: 0.24),
                  ),
                  child: _isSubmitting
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                            SizedBox(width: 8),
                            Text("Sending...", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        )
                      : const Text(
                          "Send Request",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
