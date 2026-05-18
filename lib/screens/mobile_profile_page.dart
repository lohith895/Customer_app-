import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../context/auth_context.dart';
import '../api/api.dart';
import '../widgets/mobile_bottom_nav.dart';

class MobileProfilePage extends StatefulWidget {
  static const routeName = '/account/profile-details';
  const MobileProfilePage({super.key});

  @override
  State<MobileProfilePage> createState() => _MobileProfilePageState();
}

class _MobileProfilePageState extends State<MobileProfilePage> {
  bool loading = true;
  Map<String, dynamic>? user;
  
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  String profileError = "";
  bool isSavingProfile = false;

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  String phoneError = "";
  String savedPhoneInput = "";
  bool otpSent = false;
  String otpPhone = "";
  int otpTimer = 0;
  bool canResendOtp = false;
  bool isSendingOtp = false;
  bool isVerifyingPhone = false;
  bool isEditingPhone = false;
  Timer? _timer;

  bool showPasswordForm = false;
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  Map<String, String> passwordErrors = {};
  bool isSubmittingPassword = false;
  bool isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // --- Helpers ---

  Map<String, String> _splitName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return {"firstName": "", "lastName": ""};
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return {"firstName": parts[0], "lastName": ""};
    return {
      "firstName": parts[0],
      "lastName": parts.sublist(1).join(" "),
    };
  }

  String _joinName(String first, String last) =>
      [first.trim(), last.trim()].where((s) => s.isNotEmpty).join(" ").trim();

  String _getPhoneDigits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 10 ? digits.substring(digits.length - 10) : digits;
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      otpTimer = 30;
      canResendOtp = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (otpTimer == 0) {
        setState(() => canResendOtp = true);
        timer.cancel();
      } else {
        setState(() => otpTimer--);
      }
    });
  }

  // --- Logic ---

  Future<void> _fetchUserData() async {
    try {
      final response = await Api.get('/api/auth/profile');
      if (response != null) {
        setState(() {
          user = response;
          final nameParts = _splitName(user?['username'] ?? "");
          _firstNameController.text = nameParts['firstName']!;
          _lastNameController.text = nameParts['lastName']!;
          
          final initialPhone = _getPhoneDigits(
            (user?['phone'] ?? user?['phoneNumber'] ?? user?['mobile'] ?? "").toString()
          );
          _phoneController.text = initialPhone;
          savedPhoneInput = initialPhone;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        Provider.of<AuthContext>(context, listen: false).logout();
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  Future<void> _handleProfileUpdate() async {
    final fullName = _joinName(_firstNameController.text, _lastNameController.text);
    if (fullName.isEmpty) {
      setState(() => profileError = "Full name is required");
      return;
    }
    if (fullName.length < 2) {
      setState(() => profileError = "Full name must be at least 2 characters");
      return;
    }

    setState(() {
      profileError = "";
      isSavingProfile = true;
    });

    try {
      final res = await Api.put('/api/auth/profile', {"username": fullName});
      if (res != null) {
        if (!mounted) return;
        Provider.of<AuthContext>(context, listen: false).syncUser({"username": fullName});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile updated successfully")));
      }
    } finally {
      if (mounted) setState(() => isSavingProfile = false);
    }
  }

  Future<void> _handleSendPhoneOtp() async {
    final digits = _getPhoneDigits(_phoneController.text);
    if (digits.length != 10) {
      setState(() => phoneError = "Please enter a valid 10-digit phone number");
      return;
    }

    setState(() {
      phoneError = "";
      isSendingOtp = true;
    });

    try {
      final res = await Api.post('/api/auth/send-otp', {
        "phone": digits,
        "isRegistration": false,
      });

      if (res != null && res['success'] == true) {
        setState(() {
          otpSent = true;
          otpPhone = digits;
          _otpController.clear();
        });
        _startTimer();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP sent successfully!")));
      }
    } finally {
      if (mounted) setState(() => isSendingOtp = false);
    }
  }

  Future<void> _handleVerifyPhoneOtp() async {
    final targetPhone = otpPhone.isNotEmpty ? otpPhone : _getPhoneDigits(_phoneController.text);
    if (_otpController.text.length != 6) {
      setState(() => phoneError = "Please enter a valid 6-digit OTP");
      return;
    }

    setState(() {
      phoneError = "";
      isVerifyingPhone = true;
    });

    try {
      await Api.post('/api/auth/verify-otp-only', {
        "phone": targetPhone,
        "otp": _otpController.text,
      });

      final res = await Api.post('/api/auth/profile/link-phone', {"phone": targetPhone});
      if (res != null) {
        if (!mounted) return;
        final linkedUser = res['user'] ?? {};
        Provider.of<AuthContext>(context, listen: false).syncUser(linkedUser);
        
        final verifiedDigits = _getPhoneDigits((linkedUser['phone'] ?? targetPhone).toString());
        setState(() {
          _phoneController.text = verifiedDigits;
          savedPhoneInput = verifiedDigits;
          otpSent = false;
          isEditingPhone = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Phone number verified successfully")));
      }
    } finally {
      if (mounted) setState(() => isVerifyingPhone = false);
    }
  }

  Future<void> _handlePasswordChange() async {
    final pass = _newPasswordController.text;
    final conf = _confirmPasswordController.text;
    Map<String, String> errors = {};
    
    if (pass.isEmpty) {
      errors['newPassword'] = "New password is required";
    } else if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*#?&]{8,}$').hasMatch(pass)) {
      errors['newPassword'] = "Use 8+ characters with letters and numbers";
    }

    if (conf.isEmpty) {
      errors['confirmPassword'] = "Please confirm your password";
    } else if (pass != conf) {
      errors['confirmPassword'] = "Passwords do not match";
    }

    if (errors.isNotEmpty) {
      setState(() => passwordErrors = errors);
      return;
    }

    setState(() {
      passwordErrors = {};
      isSubmittingPassword = true;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) throw Exception("No user found");

      await currentUser.updatePassword(pass);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password updated successfully")));
      if (mounted) {
        setState(() {
          _newPasswordController.clear();
          _confirmPasswordController.clear();
          showPasswordForm = false;
        });
      }
    } catch (e) {
      if (e is FirebaseAuthException && e.code == 'requires-recent-login') {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login again to change your password")));
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      }
    } finally {
      if (mounted) setState(() => isSubmittingPassword = false);
    }
  }

  Future<void> _handleLogout() async {
    setState(() => isLoggingOut = true);
    try {
      if (!mounted) return;
      await Provider.of<AuthContext>(context, listen: false).logout();
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    } finally {
      if (mounted) setState(() => isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7F7F5),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF334155))),
      );
    }

    final phoneDigits = _getPhoneDigits(_phoneController.text);
    final isPhoneVerified = user?['isPhoneVerified'] == true;
    final isSameAsSaved = phoneDigits.isNotEmpty && phoneDigits == savedPhoneInput;
    final showVerifiedBadge = isSameAsSaved;
    final hasVerifiedState = isPhoneVerified || showVerifiedBadge;
    final showVerificationFlow = isEditingPhone && phoneDigits.length == 10 && !isSameAsSaved;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      bottomNavigationBar: const MobileBottomNav(activeKey: 'profile'),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.pushReplacementNamed(context, '/');
              }
            },
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back, size: 16, color: Color(0xFF475569)),
            ),
          ),
        ),
        title: const Text("Profile", style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.pushReplacementNamed(context, '/');
          }
        },
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Name & Phone Section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 30, offset: const Offset(0, 8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: _buildFieldLabel("First Name")),
                      const SizedBox(width: 12),
                      Expanded(child: _buildFieldLabel("Last Name")),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildInput(_firstNameController, "First name", onChanged: (v) => setState(() => profileError = ""))),
                      const SizedBox(width: 12),
                      Expanded(child: _buildInput(_lastNameController, "Last name", onChanged: (v) => setState(() => profileError = ""))),
                    ],
                  ),
                  if (profileError.isNotEmpty)
                    Padding(padding: const EdgeInsets.only(top: 8), child: Text(profileError, style: const TextStyle(color: Colors.red, fontSize: 12))),
                  
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      SizedBox(width: 96, child: _buildFieldLabel("Country")),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildFieldLabel("Phone Number"),
                            Row(
                              children: [
                                if (showVerifiedBadge)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                                    child: const Row(
                                      children: [
                                        Icon(LucideIcons.checkCircle2, size: 14, color: Color(0xFF15803D)),
                                        SizedBox(width: 4),
                                        Text("Verified", style: TextStyle(color: Color(0xFF15803D), fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                if (hasVerifiedState && !otpSent)
                                  TextButton(
                                    onPressed: () => setState(() {
                                      if (isEditingPhone) {
                                        _phoneController.text = savedPhoneInput;
                                        isEditingPhone = false;
                                        otpSent = false;
                                      } else {
                                        isEditingPhone = true;
                                      }
                                    }),
                                    style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.only(left: 8)),
                                    child: Text(isEditingPhone ? "Cancel" : "Edit", style: const TextStyle(color: Color(0xFF475569), fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 96, height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                        child: const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("+91", style: TextStyle(fontSize: 14)), Icon(Icons.arrow_drop_down, color: Color(0xFF94A3B8))]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInput(
                          _phoneController, 
                          "Enter phone number", 
                          readOnly: (!isEditingPhone && hasVerifiedState) || otpSent,
                          keyboardType: TextInputType.phone,
                          onChanged: (v) {
                            if (v.length > 10) _phoneController.text = v.substring(0, 10);
                            setState(() {
                              phoneError = "";
                              if (_getPhoneDigits(v).length < 10) otpSent = false;
                            });
                          }
                        ),
                      ),
                    ],
                  ),

                  if (showVerificationFlow)
                    _buildVerificationBox(),

                  const SizedBox(height: 16),
                  _buildFieldLabel("Email"),
                  const SizedBox(height: 8),
                  _buildInput(TextEditingController(text: user?['email'] ?? ""), "No email linked", readOnly: true),

                  const SizedBox(height: 16),
                  _buildButton(
                    label: "Save Profile", 
                    onPressed: _handleProfileUpdate, 
                    isLoading: isSavingProfile
                  ),
                ],
              ),
            ),

            // Password Section
            const SizedBox(height: 12),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 30, offset: const Offset(0, 8))]),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => showPasswordForm = !showPasswordForm),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(20)),
                            child: const Text("Change your password", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                          ),
                          Icon(LucideIcons.chevronRight, size: 16, color: const Color(0xFF94A3B8), 
                            textDirection: showPasswordForm ? TextDirection.rtl : TextDirection.ltr
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showPasswordForm)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(),
                          const SizedBox(height: 12),
                          _buildFieldLabel("New Password"),
                          const SizedBox(height: 8),
                          _buildInput(_newPasswordController, "Enter new password", obscureText: true),
                          if (passwordErrors.containsKey('newPassword'))
                            Padding(padding: const EdgeInsets.only(top: 4), child: Text(passwordErrors['newPassword']!, style: const TextStyle(color: Colors.red, fontSize: 12))),
                          
                          const SizedBox(height: 12),
                          _buildFieldLabel("Confirm Password"),
                          const SizedBox(height: 8),
                          _buildInput(_confirmPasswordController, "Confirm new password", obscureText: true),
                          if (passwordErrors.containsKey('confirmPassword'))
                            Padding(padding: const EdgeInsets.only(top: 4), child: Text(passwordErrors['confirmPassword']!, style: const TextStyle(color: Colors.red, fontSize: 12))),
                          
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _buildButton(label: "Update Password", onPressed: _handlePasswordChange, isLoading: isSubmittingPassword),
                              const SizedBox(width: 12),
                              TextButton(onPressed: () => setState(() => showPasswordForm = false), child: const Text("Cancel", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/account/address'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text("Addresses", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                            Text("Manage delivery addresses from your account.", style: TextStyle(fontSize: 14, color: Color(0xFF64748B))),
                          ]),
                          const Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Logout Section
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 30, offset: const Offset(0, 8))]),
              child: InkWell(
                onTap: isLoggingOut ? null : _handleLogout,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                        child: isLoggingOut ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF334155))) : const Icon(LucideIcons.logOut, size: 16, color: Color(0xFF334155)),
                      ),
                      const SizedBox(width: 12),
                      const Text("Logout", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildFieldLabel(String label) {
    return Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)));
  }

  Widget _buildInput(TextEditingController controller, String hint, {bool readOnly = false, bool obscureText = false, TextInputType? keyboardType, Function(String)? onChanged}) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: readOnly ? const Color(0xFFF8FAFC) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        obscureText: obscureText,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: TextStyle(fontSize: 14, color: readOnly ? const Color(0xFF64748B) : Colors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildButton({required String label, required VoidCallback onPressed, bool isLoading = false}) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFEFE4BF),
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        disabledBackgroundColor: const Color(0xFFEFE4BF).withValues(alpha: 0.6),
      ),
      child: isLoading 
        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1E293B)))
        : Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildVerificationBox() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFEF3C7))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.alertTriangle, size: 20, color: Color(0xFFD97706)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(otpSent ? "Verify your updated phone number" : "Verify your phone number", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                if (otpSent) ...[
                  const SizedBox(height: 12),
                  _buildInput(_otpController, "Enter 6-digit OTP", keyboardType: TextInputType.number, onChanged: (v) => setState(() => phoneError = "")),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildButton(label: "Verify", onPressed: _handleVerifyPhoneOtp, isLoading: isVerifyingPhone),
                      const SizedBox(width: 12),
                      if (otpTimer > 0)
                        Text("Resend in ${otpTimer}s", style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500))
                      else
                        TextButton(onPressed: _handleSendPhoneOtp, child: const Text("Resend OTP", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)))),
                    ],
                  ),
                ] else
                  _buildButton(label: "Send OTP", onPressed: _handleSendPhoneOtp, isLoading: isSendingOtp),
                if (phoneError.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(phoneError, style: const TextStyle(color: Colors.red, fontSize: 12))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
