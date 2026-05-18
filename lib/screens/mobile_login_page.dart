import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../api/api.dart';
import '../context/auth_context.dart';
import '../services/firebase_auth_service.dart';
import '../widgets/success_popup.dart';
import '../utils/image_utils.dart';
import '../utils/app_assets.dart';

class MobileLoginPage extends StatefulWidget {
  const MobileLoginPage({super.key});

  @override
  State<MobileLoginPage> createState() => _MobileLoginPageState();
}

class _MobileLoginPageState extends State<MobileLoginPage> {
  // Mode & State
  String _loginMode = "email"; // "email" or "phone"
  String _step = "login"; // "login" or "otp"
  bool _showPassword = false;
  bool _rememberDevice = false;
  bool _showForgotPassword = false;
  bool _forgotSuccess = false;

  // Controllers
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _forgotEmailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  // Loading & Errors
  bool _loading = false;
  bool _googleLoading = false;
  bool _forgotLoading = false;
  String? _error;
  String? _forgotError;
  bool _showInconsistentError = false;

  void _setError(String? msg) {
    setState(() {
      _error = msg;
      _showInconsistentError = msg != null && (msg.contains("sync issue") || msg.contains("data inconsistent"));
    });
  }

  String _normalizeIdentifier(String input) {
    return input.trim().toLowerCase();
  }

  Future<void> _handleLoginSubmit() async {
    if (_identifierController.text.isEmpty) {
      _setError("Please enter your ${_loginMode == 'email' ? 'email' : 'phone number'}");
      return;
    }
    if (_loginMode == "email" && _passwordController.text.isEmpty) {
      _setError("Please enter your password");
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final identifier = _normalizeIdentifier(_identifierController.text);
      final endpoint = _loginMode == "email" ? '/api/auth/email-direct-login' : '/api/auth/phone-direct-login';
      final body = {
        _loginMode == "email" ? 'email' : 'phone': identifier,
        'password': _loginMode == "email" ? _passwordController.text : null,
        'mode': _loginMode,
        'remember': _rememberDevice,
      };

      final res = await Api.post(endpoint, body);

      if (res != null && res['success'] == true) {
        if (!mounted) return;
        final authCtx = Provider.of<AuthContext>(context, listen: false);
        final token = res['token']?.toString();
        final userData = (res['user'] ?? res['data']) as Map<String, dynamic>?;

        if (token != null && userData != null) {
          await authCtx.login(token, userData);
          if (mounted) {
            SuccessPopupHelper.show(context, "Login successful!");
            Navigator.pushReplacementNamed(context, '/');
          }
        } else {
          _setError("Incomplete user data from server");
        }
      } else {
        // Handle 401 or specific message for phone login
        final msg = res?['message']?.toString() ?? "";
        if (_loginMode == "phone" && (msg.contains("Device not recognized") || msg.contains("OTP first"))) {
           // Call sendLoginOTP
           await _handleSendLoginOTP(identifier);
        } else {
           _setError(msg.isNotEmpty ? msg : "Login failed");
        }
      }
    } catch (e) {
      if (_loginMode == "phone" && e.toString().contains("401")) {
         await _handleSendLoginOTP(_normalizeIdentifier(_identifierController.text));
      } else {
         _setError(e.toString().replaceAll("Exception: ", ""));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleSendLoginOTP(String phone) async {
    setState(() => _loading = true);
    try {
      final res = await Api.post('/api/auth/send-login-otp', {'phone': phone});
      if (res != null && res['success'] == true) {
        setState(() {
          _step = "otp";
          _error = null;
        });
      } else {
        _setError(res?['message'] ?? "Failed to send OTP");
      }
    } catch (e) {
      _setError("Failed to send OTP: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isProcessingVerify = false;

  Future<void> _handleVerifyOTP() async {
    if (_isProcessingVerify) return;
    
    if (_otpController.text.length != 6) {
      _setError("Please enter 6-digit OTP");
      return;
    }

    setState(() {
      _loading = true;
      _isProcessingVerify = true;
      _error = null;
    });

    try {
      final identifier = _normalizeIdentifier(_identifierController.text);
      final res = await Api.post('/api/auth/verify-login-otp', {
        'phone': identifier,
        'otp': _otpController.text,
        'rememberDevice': _rememberDevice,
        'deviceName': 'Mobile Device'
      });

      if (res != null && res['success'] == true) {
        if (!mounted) return;
        final authCtx = Provider.of<AuthContext>(context, listen: false);
        final token = res['token']?.toString();
        final userData = (res['user'] ?? res['data']) as Map<String, dynamic>?;

        if (token != null && userData != null) {
          await authCtx.login(token, userData);
          if (mounted) {
            SuccessPopupHelper.show(context, "Login successful!");
            Navigator.pushReplacementNamed(context, '/');
          }
        }
      } else {
        _setError(res?['message'] ?? "Verification failed");
      }
    } catch (e) {
      _setError("Verification error: $e");
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _isProcessingVerify = false;
        });
      }
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });

    try {
      // 1. Use the existing service to sign in with Firebase
      final userCredential = await FirebaseAuthService.signInWithGoogle();
      
      if (userCredential != null && userCredential.user != null) {
        final user = userCredential.user!;
        final String? idToken = await user.getIdToken();
        debugPrint("🚀 Sending Google ID Token to backend...");

        // 2. Send the token to your backend
        final res = await Api.post('/api/auth/google-login', {
          'idToken': idToken,
          'name': user.displayName,
        });

        if (res != null && res['success'] == true) {
          if (!mounted) return;
          final authCtx = Provider.of<AuthContext>(context, listen: false);
          final token = res['token']?.toString();
          final userData = (res['user'] ?? res['data']) as Map<String, dynamic>?;

          if (token != null && userData != null) {
            await authCtx.login(token, userData);
            if (mounted) {
              SuccessPopupHelper.show(context, "Login successful!");
              Navigator.pushReplacementNamed(context, '/');
            }
          } else {
            _setError("Incomplete Google user data");
          }
        } else {
          _setError(res?['message'] ?? "Google login failed");
        }
      }
    } catch (e) {
      _setError("Google login error: $e");
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    if (_forgotEmailController.text.isEmpty) {
      setState(() => _forgotError = "Please enter your email");
      return;
    }

    setState(() {
      _forgotLoading = true;
      _forgotError = null;
    });

    try {
      final res = await Api.post('/api/auth/forgot-password', {
        'email': _normalizeIdentifier(_forgotEmailController.text),
      });

      if (res != null && res['success'] == true) {
        setState(() => _forgotSuccess = true);
      } else {
        setState(() => _forgotError = res?['message'] ?? "Failed to send reset link");
      }
    } catch (e) {
      setState(() => _forgotError = e.toString().replaceAll("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _forgotLoading = false);
    }
  }

  Future<void> _handleCleanupUser() async {
    setState(() => _loading = true);
    try {
      final res = await Api.post('/api/auth/cleanup-sync-issue', {
        'identifier': _normalizeIdentifier(_identifierController.text),
      });
      if (res != null && res['success'] == true) {
        if (mounted) Navigator.pushNamed(context, '/register');
      } else {
        _setError(res?['message'] ?? "Cleanup failed");
      }
    } catch (e) {
      _setError("Cleanup error: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleBackToLogin() {
    setState(() {
      _showForgotPassword = false;
      _forgotSuccess = false;
      _forgotError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showForgotPassword) {
      return _buildForgotPasswordScreen();
    }
    if (_step == "otp") {
      return _buildOtpScreen();
    }
    return _buildLoginScreen();
  }

  Widget _buildOtpScreen() {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => setState(() => _step = "login"),
        ),
        title: const Text("OTP Verification", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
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
            if (_error != null) _buildErrorDisplay(),
            const SizedBox(height: 40),
            const Icon(Icons.mark_email_read_outlined, size: 80, color: Color(0xFFE85D04)),
            const SizedBox(height: 24),
            const Text("Verification Code", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text("Please enter the 6-digit code sent to", style: TextStyle(color: Colors.grey.shade600)),
            Text(_identifierController.text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 40),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 8),
              decoration: InputDecoration(
                counterText: "",
                hintText: "000000",
                hintStyle: TextStyle(color: Colors.grey.shade300, letterSpacing: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE85D04), width: 2)),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _handleVerifyOTP,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE85D04),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                ),
                child: _loading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Verify & Log in", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: _loading ? null : () => _handleSendLoginOTP(_normalizeIdentifier(_identifierController.text)),
              child: const Text("Resend Code", style: TextStyle(color: Color(0xFFE85D04), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForgotPasswordScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEFF6FF), Colors.white, Color(0xFFF5F3FF)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 40,
                    offset: const Offset(0, 10),
                  ),
                ],
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: _forgotSuccess ? _buildForgotSuccessState() : _buildForgotFormState(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForgotFormState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _handleBackToLogin,
            icon: const Icon(Icons.arrow_back, size: 18, color: Colors.grey),
            label: const Text("Back to Login", style: TextStyle(color: Colors.grey, fontSize: 14)),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 80,
          width: 80,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF7C3AED)]),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0xFF3B82F6), blurRadius: 10, spreadRadius: 1)],
          ),
          child: const Icon(Icons.key, size: 40, color: Colors.white),
        ),
        const SizedBox(height: 24),
        const Text("Forgot Password?", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        const SizedBox(height: 12),
        const Text(
          "No worries! Enter your email and we'll send you a reset link.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 24),
        if (_forgotError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), border: Border(left: BorderSide(color: Colors.red.shade500, width: 4)), borderRadius: BorderRadius.circular(8)),
            child: Text(_forgotError!, style: TextStyle(color: Colors.red.shade700, fontSize: 14)),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Email Address", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF374151), fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _forgotEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: "you@example.com",
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 2)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _forgotLoading ? null : _handleForgotPassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
            ),
            child: _forgotLoading 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text("Send Reset Link", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildForgotSuccessState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 80,
          width: 80,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)]),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.mail, size: 40, color: Colors.white),
        ),
        const SizedBox(height: 24),
        const Text("Check Your Email", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        const SizedBox(height: 12),
        const Text("We've sent a password reset link to:", style: TextStyle(color: Colors.grey, fontSize: 14)),
        Text(_forgotEmailController.text, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111827), fontSize: 16)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFEFF6FF), border: Border.all(color: const Color(0xFFBFDBFE)), borderRadius: BorderRadius.circular(16)),
          child: const Text("Tip: Check your spam folder if you don't see the email in your inbox.", style: TextStyle(color: Color(0xFF1E40AF), fontSize: 13)),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _handleBackToLogin,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: const Text("Back to Login", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginScreen() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                children: [
                  Center(
                    child: ImageUtils.buildImage(
                      AppAssets.logo,
                      height: 60,
                      errorWidget: const Text('Ai', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900, fontSize: 32)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, size: 24, color: Color(0xFF111827)),
                      ),
                      const SizedBox(width: 8),
                      const Text("Log in", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                    ],
                  ),
                ],
              ),
            ),
            // Tabs
            Container(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6)))),
              child: Row(
                children: [
                  _buildTab("Email", "email"),
                  _buildTab("Phone number", "phone"),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  children: [
                    if (_error != null) _buildErrorDisplay(),
                    
                    // Login Form
                    _buildLoginForm(),

                    const SizedBox(height: 32),
                    // OR divider
                    Row(
                      children: [
                        const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text("Or continue with", style: TextStyle(color: Colors.grey.shade400, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                        const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Social Login
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: (_loading || _googleLoading) ? null : _handleGoogleLogin,
                        icon: const FaIcon(FontAwesomeIcons.google, color: Colors.red, size: 18),
                        label: Text(_googleLoading ? "Signing in..." : "Continue with Google", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don’t have an account? ", style: TextStyle(color: Colors.grey)),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/register'),
                          child: const Text("Sign up", style: TextStyle(color: Color(0xFFE85D04), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),
                    const Text(
                      "By continuing, you have read and agree to the Terms of Use and Privacy Policy",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String label, String mode) {
    bool isActive = _loginMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _loginMode = mode;
          _error = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: isActive ? Colors.black : Colors.transparent, width: 2)),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? const Color(0xFF111827) : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border(left: BorderSide(color: Colors.red.shade500, width: 4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_error!, style: TextStyle(color: Colors.red.shade700, fontSize: 14)),
          if (_error!.contains("not found") || _error!.contains("not registered"))
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/register'),
                child: const Text("Create Account →", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          if (_error!.contains("expired") || _error!.contains("not found"))
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: GestureDetector(
                onTap: () => _handleSendLoginOTP(_normalizeIdentifier(_identifierController.text)),
                child: const Text("Resend OTP →", style: TextStyle(color: Color(0xFFE85D04), fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          if (_showInconsistentError)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFEFCE8), border: Border.all(color: const Color(0xFFFEF08A)), borderRadius: BorderRadius.circular(8)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFCA8A04)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Data Sync Issue", style: TextStyle(color: Color(0xFF854D0E), fontWeight: FontWeight.bold, fontSize: 14)),
                        const Text("Click below to clean up and register again.", style: TextStyle(color: Color(0xFFA16207), fontSize: 12)),
                        GestureDetector(
                          onTap: _handleCleanupUser,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(_loading ? "Cleaning up..." : "Fix & Register Again", style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      children: [
        TextField(
          controller: _identifierController,
          keyboardType: _loginMode == "phone" ? TextInputType.phone : TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: _loginMode == "phone" ? "Phone number" : "Email",
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD1D5DB))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE85D04))),
          ),
        ),
        const SizedBox(height: 24),
        if (_loginMode == "email") ...[
          TextField(
            controller: _passwordController,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              hintText: "Password",
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              suffixIcon: IconButton(
                icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD1D5DB))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE85D04))),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                _showForgotPassword = true;
                _forgotEmailController.text = _identifierController.text;
              }),
              child: const Text("Forgot Password?", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
        Row(
          children: [
            Checkbox(
              value: _rememberDevice,
              onChanged: (val) => setState(() => _rememberDevice = val ?? false),
              activeColor: const Color(0xFFE85D04),
            ),
            const Text("Remember my device", style: TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _handleLoginSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE85D04),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
              elevation: 4,
            ),
            child: _loading 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text("Log in", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}
