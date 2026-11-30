import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';

class SignInScreen extends StatefulWidget {
  final void Function(String, String)? onLogin;
  final VoidCallback? onBack;
  final VoidCallback? onGoToSignUp;

  const SignInScreen({
    super.key,
    this.onLogin,
    this.onBack,
    this.onGoToSignUp,
  });

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _idCtrl = TextEditingController();
  final TextEditingController _pwCtrl = TextEditingController();
  bool _showPw = false;
  bool _isSubmitting = false;
  int _recoveryStep = 0;
  bool _recoveryUsePhone = false; // false = Email (default), true = Phone
  final TextEditingController _recIdCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final TextEditingController _newPwCtrl = TextEditingController();
  final TextEditingController _confirmPwCtrl = TextEditingController();
  bool _showNewPw = false;
  bool _showConfirmPw = false;

  // Rate Limiting & Timers
  int _resendCooldown = 30;
  int _resendAttempts = 0;
  bool _isLockedOut = false;
  DateTime? _lockoutExpiry;

  Future<void> showSystemGoogleAccounts(
    BuildContext context, {
    required Function(String) onAccountSelected,
  }) async {
    // Temporary implementation or placeholder
    onAccountSelected('Enter email or mobile number');
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwCtrl.dispose();
    _recIdCtrl.dispose();
    for (var c in _otpCtrls) {
      c.dispose();
    }
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    setState(() => _isSubmitting = true);
    final input = _idCtrl.text.trim();
    final pw = _pwCtrl.text;

    if (input.isEmpty || pw.isEmpty) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter your Email or Phone and Password.')),
      );
      return;
    }

    try {
      String emailToUse = input;

      // If input is a phone number, fetch the correct email from app_users
      if (!input.contains('@')) {
        final userRecord = await Supabase.instance.client
            .from('app_users')
            .select('email')
            .eq('phone_number', input)
            .maybeSingle();

        if (userRecord == null || userRecord['email'] == null) {
          throw Exception('No account found for this phone number.');
        }
        emailToUse = userRecord['email'].toString();
      }

      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: emailToUse,
        password: pw,
      );

      if (res.session != null && mounted) {
        setState(() => _isSubmitting = false);
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => const MainShellScreen(showStreakOnEntry: true)),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.75),
            radius: 1.2,
            colors: [
              Color(0xFF380D25),
              Color(0xFF200816),
              Color(0xFF14040E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar: < Back Button + Header Title
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_recoveryStep > 0) {
                          setState(() => _recoveryStep = 0);
                        } else {
                          if (Navigator.canPop(context)) {
                            Navigator.of(context).pop();
                          } else {
                            widget.onBack?.call();
                          }
                        }
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0x1AFF8DA1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0x40FF8DA1)),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 16,
                          color: Color(0xFFFF8DA1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _recoveryStep == 0
                          ? 'YOUNME SIGN IN'
                          : 'PASSWORD RECOVERY',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Color(0xFFFF8DA1),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: _recoveryStep == 0
                      ? _buildLoginForm()
                      : _buildRecoveryFlow(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Welcome Back 👋',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Sign in with your credentials to check admirer stack & live calls.',
          style: TextStyle(fontSize: 13, color: Color(0xFFE2C0CE), height: 1.4),
        ),
        const SizedBox(height: 24),
        const Row(
          children: [
            Icon(Icons.mail_outline, size: 14, color: Color(0xFFFF8DA1)),
            SizedBox(width: 6),
            Text('Email or Phone Number',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFF8DA1))),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0x8C2B091C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x38FF8DA1)),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: _idCtrl,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'e.g. aarav.kapoor@younme.love',
              hintStyle: TextStyle(color: Color(0x66FF8DA1), fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Icon(Icons.lock_outline, size: 14, color: Color(0xFFFF8DA1)),
            SizedBox(width: 6),
            Text('Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFF8DA1))),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0x8C2B091C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x38FF8DA1)),
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _pwCtrl,
                  obscureText: !_showPw,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '••••••••',
                    hintStyle:
                        TextStyle(color: Color(0x66FF8DA1), fontSize: 13),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _showPw = !_showPw),
                child: Icon(_showPw ? Icons.visibility : Icons.visibility_off,
                    size: 18, color: const Color(0xFFFF8DA1)),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              _recoveryStep = 1;
              _recoveryUsePhone = false; // Default to Email
              _recIdCtrl.text = _idCtrl.text;
            }),
            child: const Text('Forgot Password?',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFF8DA1))),
          ),
        ),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: _isSubmitting ? null : _handleLogin,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                  colors: [Color(0xFFFF8DA1), Color(0xFFFF4D88)]),
            ),
            alignment: Alignment.center,
            child: const Text('Sign in to YoUnMe',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildRecoveryFlow() {
    // Check if lockout active
    if (_isLockedOut && _lockoutExpiry != null) {
      if (DateTime.now().isBefore(_lockoutExpiry!)) {
        final remaining = _lockoutExpiry!.difference(DateTime.now()).inMinutes;
        return Column(
          children: [
            const SizedBox(height: 40),
            const Icon(Icons.lock_clock, size: 64, color: Color(0xFFFF8DA1)),
            const SizedBox(height: 20),
            const Text('Too Many Requests',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            const SizedBox(height: 10),
            Text(
                'You have exceeded the maximum resend attempts. Please try again in $remaining minutes.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFE2C0CE))),
          ],
        );
      } else {
        setState(() {
          _isLockedOut = false;
          _resendAttempts = 0;
        });
      }
    }

    if (_recoveryStep == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Text('Reset Password 🔑',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            _recoveryUsePhone
                ? 'Step 1 of 3: Enter your registered Mobile Number to receive a 6-digit recovery OTP.'
                : 'Step 1 of 3: Enter your registered Email to receive a 6-digit recovery OTP.',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFFE2C0CE), height: 1.4),
          ),
          const SizedBox(height: 24),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0x8C2B091C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x38FF8DA1)),
            ),
            alignment: Alignment.centerLeft,
            child: TextField(
              controller: _recIdCtrl,
              keyboardType: _recoveryUsePhone
                  ? TextInputType.phone
                  : TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: _recoveryUsePhone
                    ? 'Registered Mobile Number'
                    : 'Registered Email Address',
                hintStyle:
                    const TextStyle(color: Color(0x66FF8DA1), fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                _recoveryUsePhone = !_recoveryUsePhone;
                _recIdCtrl.clear();
              }),
              child: Text(
                _recoveryUsePhone
                    ? 'Use email address instead'
                    : 'Use mobile number instead',
                style: const TextStyle(
                    color: Color(0xFFFF8DA1),
                    fontWeight: FontWeight.w700,
                    fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final input = _recIdCtrl.text.trim();
              if (input.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Please enter your credential.')));
                return;
              }

              try {
                // Validate whether account exists in app_users first
                final query = _recoveryUsePhone
                    ? Supabase.instance.client
                        .from('app_users')
                        .select()
                        .eq('phone_number', input)
                    : Supabase.instance.client
                        .from('app_users')
                        .select()
                        .eq('email', input);

                final result = await query.maybeSingle();
                if (result == null) {
                  throw Exception(
                      'No account found for this ${_recoveryUsePhone ? 'mobile number' : 'email'}.');
                }

                if (_recoveryUsePhone) {
                  await Supabase.instance.client.auth
                      .signInWithOtp(phone: '+91$input');
                } else {
                  await Supabase.instance.client.auth
                      .resetPasswordForEmail(input);
                }

                if (mounted) {
                  setState(() => _recoveryStep = 2);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('6-digit recovery code sent to $input')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Account validation error: $e')),
                  );
                }
              }
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF8DA1), Color(0xFFFF4D88)]),
              ),
              alignment: Alignment.center,
              child: const Text('Send Verification Code →',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ],
      );
    } else if (_recoveryStep == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Text('Enter 6-Digit OTP 🛡️',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            'Step 2 of 3: We have sent a confirmation 6-digit verification code to ${_recoveryUsePhone ? 'mobile' : 'email'} (${_recIdCtrl.text}). It expires in 10 minutes.',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFFE2C0CE), height: 1.4),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (idx) {
              return Container(
                width: 44,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0x8C2B091C),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x66FF8DA1)),
                ),
                alignment: Alignment.center,
                child: TextField(
                  controller: _otpCtrls[idx],
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                      border: InputBorder.none, counterText: ''),
                  onChanged: (val) {
                    if (val.isNotEmpty && idx < 5) {
                      FocusScope.of(context).nextFocus();
                    }
                  },
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Resend available in 0:$_resendCooldown s',
                  style:
                      const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              TextButton(
                onPressed: _resendCooldown > 0
                    ? null
                    : () async {
                        if (_resendAttempts >= 3) {
                          setState(() {
                            _isLockedOut = true;
                            _lockoutExpiry =
                                DateTime.now().add(const Duration(hours: 1));
                          });
                          return;
                        }
                        setState(() {
                          _resendAttempts++;
                          _resendCooldown = 30;
                        });
                        // Resend code logic
                        try {
                          if (_recoveryUsePhone) {
                            await Supabase.instance.client.auth.signInWithOtp(
                                phone: '+91${_recIdCtrl.text.trim()}');
                          } else {
                            await Supabase.instance.client.auth
                                .resetPasswordForEmail(_recIdCtrl.text.trim());
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('New verification code sent!')));
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Resend failed: $e')));
                          }
                        }
                      },
                child: const Text('Resend Code',
                    style: TextStyle(
                        color: Color(0xFFFF8DA1), fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final otpCode = _otpCtrls.map((c) => c.text.trim()).join();
              if (otpCode.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Please enter all 6 digits of the OTP.')));
                return;
              }
              try {
                if (_recoveryUsePhone) {
                  await Supabase.instance.client.auth.verifyOTP(
                    phone: '+91${_recIdCtrl.text.trim()}',
                    token: otpCode,
                    type: OtpType.recovery,
                  );
                } else {
                  await Supabase.instance.client.auth.verifyOTP(
                    email: _recIdCtrl.text.trim(),
                    token: otpCode,
                    type: OtpType.recovery,
                  );
                }
                if (mounted) setState(() => _recoveryStep = 3);
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Invalid or expired OTP: $e')));
                }
              }
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF8DA1), Color(0xFFFF4D88)]),
              ),
              alignment: Alignment.center,
              child: const Text('Verify & Proceed →',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Text('Create New Password 🔒',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          const SizedBox(height: 6),
          const Text(
              'Step 3 of 3: Choose a strong password different from your old password.',
              style: TextStyle(
                  fontSize: 13, color: Color(0xFFE2C0CE), height: 1.4)),
          const SizedBox(height: 20),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0x8C2B091C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x38FF8DA1)),
            ),
            alignment: Alignment.centerLeft,
            child: TextField(
              controller: _newPwCtrl,
              obscureText: !_showNewPw,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'New Password',
                hintStyle:
                    const TextStyle(color: Color(0x66FF8DA1), fontSize: 13),
                suffixIcon: IconButton(
                  icon: Icon(
                      _showNewPw ? Icons.visibility : Icons.visibility_off,
                      color: const Color(0xFFFF8DA1),
                      size: 18),
                  onPressed: () => setState(() => _showNewPw = !_showNewPw),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0x8C2B091C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x38FF8DA1)),
            ),
            alignment: Alignment.centerLeft,
            child: TextField(
              controller: _confirmPwCtrl,
              obscureText: !_showConfirmPw,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Confirm New Password',
                hintStyle:
                    const TextStyle(color: Color(0x66FF8DA1), fontSize: 13),
                suffixIcon: IconButton(
                  icon: Icon(
                      _showConfirmPw ? Icons.visibility : Icons.visibility_off,
                      color: const Color(0xFFFF8DA1),
                      size: 18),
                  onPressed: () =>
                      setState(() => _showConfirmPw = !_showConfirmPw),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final newPw = _newPwCtrl.text;
              final confirmPw = _confirmPwCtrl.text;

              if (newPw.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content:
                        Text('Password must be at least 6 characters long.')));
                return;
              }
              if (newPw != confirmPw) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Passwords do not match!')));
                return;
              }

              try {
                // Update user password in Supabase Auth
                await Supabase.instance.client.auth
                    .updateUser(UserAttributes(password: newPw));
                if (mounted) {
                  setState(() => _recoveryStep = 0);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Password updated successfully! Please sign in with your new password.')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update password: $e')));
                }
              }
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF8DA1), Color(0xFFFF4D88)]),
              ),
              alignment: Alignment.center,
              child: const Text('Save Password & Sign In →',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ],
      );
    }
  }
}
