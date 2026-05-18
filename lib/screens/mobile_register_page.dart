import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../api/api.dart';
import '../context/auth_context.dart';
import '../widgets/success_popup.dart';
import '../utils/image_utils.dart';
import '../utils/app_assets.dart';

class MobileRegisterPage extends StatefulWidget {
  static const routeName = '/register';
  const MobileRegisterPage({super.key});

  @override
  State<MobileRegisterPage> createState() => _MobileRegisterPageState();
}

class _MobileRegisterPageState extends State<MobileRegisterPage> {
  // Step Management: 'initial' -> 'otp' -> 'username'
  String step = "initial";
  String? contactMethod; // 'email' or 'phone'

  final Map<String, String> formData = {
    "username": "",
    "email": "",
    "password": "",
    "phone": "",
    "otp": "",
  };

  String error = "";
  bool loading = false;
  bool googleLoading = false;
  bool showPassword = false;
  bool rememberDevice = false;

  // OTP states
  bool otpSent = false;
  int otpTimer = 0;
  bool canResend = false;
  bool otpVerified = false;
  Timer? _otpTimer;

  // Already registered state
  bool showAlreadyRegistered = false;
  int redirectTimer = 3;
  Timer? _redirectTimer;

  @override
  void dispose() {
    _otpTimer?.cancel();
    _redirectTimer?.cancel();
    super.dispose();
  }

  void _startOtpTimer() {
    _otpTimer?.cancel();
    setState(() {
      otpTimer = 30;
      canResend = false;
    });
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (otpTimer == 0) {
        setState(() => canResend = true);
        timer.cancel();
      } else {
        setState(() => otpTimer--);
      }
    });
  }

  void _startRedirectTimer() {
    _redirectTimer?.cancel();
    setState(() => redirectTimer = 5);
    _redirectTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (redirectTimer == 0) {
        timer.cancel();
        Navigator.pushReplacementNamed(context, '/login');
      } else {
        setState(() => redirectTimer--);
      }
    });
  }

  // Logic Handlers

  Future<void> _handleInitialSubmit() async {
    final input = (formData['email']!.isNotEmpty ? formData['email'] : formData['phone'])!;
    if (input.isEmpty) {
      setState(() => error = "Please enter your email or phone number");
      return;
    }

    final isEmail = input.contains("@");
    final cleanPhone = input.replaceAll(RegExp(r'\D'), '');
    final isPhone = cleanPhone.length == 10 && !input.contains("@");

    if (isEmail) {
      if (formData['password']!.isEmpty || formData['password']!.length < 6) {
        setState(() => error = "Password is required and must be at least 6 characters");
        return;
      }
      setState(() {
        contactMethod = "email";
        formData['email'] = input.toLowerCase().trim();
        formData['phone'] = "";
      });
      await _sendEmailOTP(formData['email']!);
    } else if (isPhone) {
      setState(() {
        contactMethod = "phone";
        formData['phone'] = cleanPhone;
        formData['email'] = "";
      });
      await _sendPhoneOTP(cleanPhone);
    } else {
      setState(() => error = "Please enter a valid email or 10-digit phone number");
    }
  }

  Future<void> _sendEmailOTP(String email) async {
    setState(() {
      loading = true;
      error = "";
    });
    try {
      final res = await Api.post('/api/auth/send-email-otp', {
        "email": email,
        "isRegistration": true,
      });
      if (res != null && res['success'] == true) {
        if (res['devOtp'] != null) {
          debugPrint("🔥 [DEV MODE] Email OTP: ${res['devOtp']}");
        }
        setState(() {
          otpSent = true;
          step = "otp";
        });
        _startOtpTimer();
      }
    } catch (e) {
      final errorMsg = e.toString();
      if (errorMsg.contains("409")) {
        setState(() => showAlreadyRegistered = true);
        _startRedirectTimer();
      } else {
        // Try to extract message from "Exception: Api Error: 500 - {"success":false,"message":"..."}"
        String displayError = "Failed to send OTP";
        try {
          if (errorMsg.contains("{")) {
            final jsonStr = errorMsg.substring(errorMsg.indexOf("{"));
            final errorJson = Map<String, dynamic>.from(Uri.decodeComponent(jsonStr) as dynamic); // Simplified extraction
            if (errorJson['message'] != null) displayError = errorJson['message'];
          }
        } catch (_) {}
        setState(() => error = displayError);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _sendPhoneOTP(String phone) async {
    setState(() {
      loading = true;
      error = "";
    });
    try {
      final res = await Api.post('/api/auth/send-otp', {
        "phone": phone,
        "isRegistration": true,
      });
      if (res != null && res['success'] == true) {
        if (res['devOtp'] != null) {
          debugPrint("🔥 [DEV MODE] Phone OTP: ${res['devOtp']}");
        }
        setState(() {
          otpSent = true;
          step = "otp";
        });
        _startOtpTimer();
      }
    } catch (e) {
      final errorMsg = e.toString();
      if (errorMsg.contains("409")) {
        setState(() => showAlreadyRegistered = true);
        _startRedirectTimer();
      } else {
        String displayError = "Failed to send OTP";
        // Basic extraction of message if possible
        if (errorMsg.contains('"message":"')) {
           final start = errorMsg.indexOf('"message":"') + 11;
           final end = errorMsg.indexOf('"', start);
           displayError = errorMsg.substring(start, end);
        }
        setState(() => error = displayError);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _handleVerifyOTP() async {
    final otp = formData['otp']!;
    if (otp.length != 6) {
      setState(() => error = "Please enter a valid 6-digit OTP");
      return;
    }

    setState(() {
      loading = true;
      error = "";
    });

    try {
      final endpoint = contactMethod == "email" ? '/api/auth/verify-email-otp-only' : '/api/auth/verify-otp-only';
      final body = contactMethod == "email" ? {"email": formData['email'], "otp": otp} : {"phone": formData['phone'], "otp": otp};
      
      final res = await Api.post(endpoint, body);
      if (res != null && res['success'] == true) {
        setState(() {
          otpVerified = true;
          step = "username";
        });
      }
    } catch (e) {
      setState(() => error = "Invalid OTP");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _handleCompleteRegistration() async {
    final username = formData['username']!.trim();
    if (username.isEmpty) {
      setState(() => error = "Please enter a username");
      return;
    }

    setState(() {
      loading = true;
      error = "";
    });

    try {
      final endpoint = contactMethod == "email" ? '/api/auth/complete-email-registration' : '/api/auth/complete-phone-registration';
      final body = contactMethod == "email" 
        ? {"email": formData['email'], "username": username, "password": formData['password']}
        : {"phone": formData['phone'], "username": username};

      final res = await Api.post(endpoint, body);
      if (res != null && res['success'] == true) {
        if (rememberDevice) {
          // Handled via AuthContext or local storage
        }
        if (mounted) {
          SuccessPopupHelper.show(context, "Registration successful!");
          Navigator.pushReplacementNamed(context, '/login');
        }
      }
    } catch (e) {
      setState(() => error = "Registration failed");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _handleGoogleRegister() async {
    setState(() {
      googleLoading = true;
      error = "";
    });
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return;

      final res = await Api.post('/api/auth/google-auth', {
        "email": googleUser.email,
        "name": googleUser.displayName,
        "firebaseUid": googleUser.id,
      });

      if (res != null && res['success'] == true) {
        if (!mounted) return;
        final authCtx = Provider.of<AuthContext>(context, listen: false);
        final token = res['token']?.toString();
        final userData = (res['user'] ?? res['data']) as Map<String, dynamic>?;

        if (token != null && userData != null) {
          await authCtx.login(token, userData);
          if (mounted) {
            SuccessPopupHelper.show(context, "Registration successful!");
            Navigator.pushReplacementNamed(context, '/');
          }
        } else {
          setState(() => error = "Incomplete registration data");
        }
      }
    } catch (e) {
      setState(() => error = "Google registration failed");
    } finally {
      if (mounted) setState(() => googleLoading = false);
    }
  }

  void _handleBack() {
    if (step == "otp") {
      setState(() {
        step = "initial";
        contactMethod = null;
        otpSent = false;
        formData['otp'] = "";
        otpTimer = 0;
      });
    } else if (step == "username") {
      setState(() {
        step = "otp";
        otpVerified = false;
      });
    } else {
      Navigator.pop(context);
    }
    setState(() => error = "");
  }

  @override
  Widget build(BuildContext context) {
    if (showAlreadyRegistered) {
      return _buildAlreadyRegisteredView();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.black),
          onPressed: _handleBack,
        ),
        title: const Text("Register", style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade100, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Center(
              child: ImageUtils.buildImage(
                AppAssets.logo,
                height: 60,
                errorWidget: const Text('Ai', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900, fontSize: 32)),
              ),
            ),
            const SizedBox(height: 24),
            if (error.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.shade100)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [const Icon(LucideIcons.alertTriangle, size: 16, color: Colors.red), const SizedBox(width: 8), Expanded(child: Text(error, style: const TextStyle(color: Colors.red, fontSize: 13)))]),
                    if (error.contains("expired") || error.contains("not found"))
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 24),
                        child: GestureDetector(
                          onTap: _handleInitialSubmit,
                          child: const Text("Resend OTP →", style: TextStyle(color: Color(0xFFE85D04), fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                  ],
                ),
              ),

            if (step == "initial") _buildInitialStep(),
            if (step == "otp") _buildOtpStep(),
            if (step == "username") _buildUsernameStep(),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Email or Phone Number", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
        const SizedBox(height: 8),
        _buildTextField(
          hint: "name@email.com or 9876543210",
          initialValue: formData['email']!.isNotEmpty ? formData['email'] : formData['phone'],
          onChanged: (v) {
            setState(() {
              if (v.contains("@") || RegExp(r'[a-zA-Z]').hasMatch(v)) {
                formData['email'] = v;
                formData['phone'] = "";
              } else {
                formData['phone'] = v.replaceAll(RegExp(r'\D'), '');
                formData['email'] = "";
              }
              error = "";
            });
          },
        ),
        if (formData['email']!.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text("Password", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
          const SizedBox(height: 8),
          _buildTextField(
            hint: "At least 6 characters",
            obscure: !showPassword,
            suffix: IconButton(
              icon: Icon(showPassword ? LucideIcons.eyeOff : LucideIcons.eye, size: 20, color: Colors.grey),
              onPressed: () => setState(() => showPassword = !showPassword),
            ),
            onChanged: (v) => formData['password'] = v,
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Checkbox(
              value: rememberDevice,
              onChanged: (v) => setState(() => rememberDevice = v!),
              activeColor: const Color(0xFFE85D04),
            ),
            const Text("Remember me", style: TextStyle(fontSize: 14, color: Color(0xFF4B5563), fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 24),
        _buildPrimaryButton(
          label: "Continue",
          onPressed: _handleInitialSubmit,
          isLoading: loading,
          loadingLabel: "Sending OTP...",
        ),
        _buildSocialDivider(),
        _buildGoogleButton(),
        const SizedBox(height: 32),
        Center(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
              children: [
                const TextSpan(text: "Already have an account? "),
                WidgetSpan(
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(context, '/login'),
                    child: const Text("Log in →", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      children: [
        const Text("Verify details", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        const SizedBox(height: 8),
        Text(
          "OTP sent to ${contactMethod == "email" ? formData['email'] : formData['phone']}",
          style: const TextStyle(color: Color(0xFF4B5563)),
        ),
        const SizedBox(height: 32),
        _buildTextField(
          hint: "Enter 6-digit OTP",
          align: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
          onChanged: (v) {
            setState(() {
              formData['otp'] = v.replaceAll(RegExp(r'\D'), '');
              error = "";
            });
          },
        ),
        const SizedBox(height: 24),
        if (otpTimer > 0)
          Text("Resend OTP in ${otpTimer}s", style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)))
        else
          TextButton(
            onPressed: () {
              setState(() => formData['otp'] = "");
              if (contactMethod == "email") {
                _sendEmailOTP(formData['email']!);
              } else {
                _sendPhoneOTP(formData['phone']!);
              }
            },
            child: const Text("Resend OTP", style: TextStyle(color: Color(0xFFE85D04), fontWeight: FontWeight.bold)),
          ),
        const SizedBox(height: 24),
        _buildPrimaryButton(
          label: "Verify & Continue",
          onPressed: _handleVerifyOTP,
          isLoading: loading,
          loadingLabel: "Verifying...",
        ),
      ],
    );
  }

  Widget _buildUsernameStep() {
    return Column(
      children: [
        const Text("Almost there!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        const SizedBox(height: 8),
        const Text("Choose a username for your profile", style: TextStyle(color: Color(0xFF4B5563))),
        const SizedBox(height: 32),
        _buildTextField(
          hint: "e.g. johndoe",
          onChanged: (v) => formData['username'] = v,
        ),
        const SizedBox(height: 24),
        _buildPrimaryButton(
          label: "Complete Registration",
          onPressed: _handleCompleteRegistration,
          isLoading: loading,
          loadingLabel: "Creating account...",
        ),
      ],
    );
  }

  Widget _buildAlreadyRegisteredView() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(color: Color(0xFFFFEDD5), shape: BoxShape.circle),
              child: const Icon(LucideIcons.userCheck, size: 40, color: Color(0xFFEA580C)),
            ),
            const SizedBox(height: 24),
            const Text("Account Exists!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
            const SizedBox(height: 8),
            Text(
              "${contactMethod == "email" ? "This email" : "This phone number"} is already registered.",
              style: const TextStyle(color: Color(0xFF4B5563)),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFFEDD5))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFC2410C))),
                  const SizedBox(width: 12),
                  Text("Redirecting in ${redirectTimer}s...", style: const TextStyle(color: Color(0xFFC2410C), fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildPrimaryButton(
              label: "Go to Login",
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() {
                showAlreadyRegistered = false;
                formData['email'] = ""; formData['phone'] = ""; formData['password'] = "";
                step = "initial";
              }),
              child: const Text("Use different info", style: TextStyle(color: Color(0xFF6B7280), fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI Helpers ---

  Widget _buildTextField({required String hint, String? initialValue, Function(String)? onChanged, bool obscure = false, Widget? suffix, TextAlign align = TextAlign.start, TextStyle? style}) {
    return TextFormField(
      initialValue: initialValue,
      onChanged: onChanged,
      obscureText: obscure,
      textAlign: align,
      style: style ?? const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE85D04), width: 2)),
        suffixIcon: suffix,
      ),
    );
  }

  Widget _buildPrimaryButton({required String label, required VoidCallback onPressed, bool isLoading = false, String? loadingLabel}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE85D04),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 2,
        ),
        child: isLoading
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                const SizedBox(width: 12),
                Text(loadingLabel ?? "Loading...", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            )
          : Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSocialDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade200)),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text("Or", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500))),
          Expanded(child: Divider(color: Colors.grey.shade200)),
        ],
      ),
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: googleLoading ? null : _handleGoogleRegister,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (googleLoading)
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
            else ...[
              Image.network("https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg", width: 20),
              const SizedBox(width: 12),
              const Text("Continue with Google", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
            ],
          ],
        ),
      ),
    );
  }
}
