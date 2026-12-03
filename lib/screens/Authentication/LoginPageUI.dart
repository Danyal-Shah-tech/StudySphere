import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';
import 'package:study_sphere_1/screens/Authentication/SignupPageUI.dart';
import 'package:study_sphere_1/screens/Authentication/EmailValidator.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage_UI extends StatefulWidget {
  const LoginPage_UI({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage_UI> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  Timer? _emailDebounce;

  String? _emailError;
  String? _passwordError;

  bool get _isEmailValid =>
      _emailError == null && emailController.text.isNotEmpty;
  bool get _isPasswordValid =>
      _passwordError == null && passwordController.text.isNotEmpty;

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (!RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_])[A-Za-z\d\W_]{8,}$',
    ).hasMatch(value)) {
      return 'Password must include lowercase, uppercase, digit & symbol, min 8 chars';
    }
    return null;
  }

  Future<void> _validateEmail(String value) async {
    String? error;
    if (value.isEmpty) {
      error = 'Email is required';
    } else if (!EmailValidator.isValidFormat(value)) {
      error = 'Enter a valid email';
    } else {
      // Only attempt DNS/domain existence check when domain part looks complete
      final domainPart = value.contains('@') ? value.split('@').last : '';
      if (domainPart.contains('.')) {
        final exists = await EmailValidator.domainExists(value);
        if (!exists) error = 'Email domain does not exist';
      }
    }
    setState(() {
      _emailError = error;
    });
  }

  void _onEmailChanged(String value) {
    _emailDebounce?.cancel();
    _emailDebounce = Timer(const Duration(milliseconds: 600), () async {
      await _validateEmail(value.trim());
    });
  }

  void _validatePasswordInput(String value) {
    setState(() {
      _passwordError = _validatePassword(value);
    });
  }

  Future<void> _login() async {
    if (!_isEmailValid || !_isPasswordValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please correct the input fields')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      if (context.mounted) {
        // Set login flag and clear/fetch user data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);

        final appDataProvider = Provider.of<AppDataProvider>(
          context,
          listen: false,
        );
        appDataProvider.clear();
        await appDataProvider.fetchAllData();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Login successful!')));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AuthCheck()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No user found with this email.';
          break;
        case 'wrong-password':
          errorMessage = 'Incorrect password.';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email address.';
          break;
        default:
          errorMessage = 'Error: ${e.message}';
      }
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _isLoading = true);

    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      if (context.mounted) {
        // Set login flag for Google sign-in
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Signed in with Google!')));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AuthCheck()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-In failed: ${e.message}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'An unexpected error occurred during Google Sign-In.',
            ),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailResetController = TextEditingController(
      text: emailController.text,
    );

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reset Password'),
          content: TextField(
            controller: emailResetController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Enter your email'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final email = emailResetController.text.trim();
                if (email.isEmpty || !EmailValidator.isValidFormat(email)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid email')),
                  );
                  return;
                }
                Navigator.pop(context); // close dialog before async call
                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(
                    email: email,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Password reset email sent! Check your inbox.',
                      ),
                    ),
                  );
                } on FirebaseAuthException catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: ${e.message}')),
                  );
                }
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    _emailDebounce?.cancel();
    super.dispose();
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    bool obscureText = false,
    Widget? suffixIcon,
    String? errorText,
    TextInputType? keyboardType,
    void Function(String)? onChanged,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label(context)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: AppTextStyles.input(
            context,
          ).copyWith(color: isDarkMode ? AppColors.primary : null),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.input(context).copyWith(
              color:
                  isDarkMode
                      ? AppColors.darkMutedForeground
                      : AppColors.subtitle,
            ),
            filled: true,
            fillColor:
                isDarkMode ? AppColors.darkInputBackground : AppColors.muted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            suffixIcon: suffixIcon,
            errorText: errorText,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardWidth = 400.0;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width:
                MediaQuery.of(context).size.width < cardWidth
                    ? MediaQuery.of(context).size.width * 0.95
                    : cardWidth,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 32),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/Logo.png', // <-- Use your actual logo path here
                  height: 100,
                ),
                // const CircleAvatar(
                //   radius: 36,
                //   backgroundColor: AppColors.primary,
                //   child: Icon(Icons.person, color: Colors.white, size: 38),
                // ),
                // const SizedBox(height: 24),
                // Text('Welcome Back', style: AppTextStyles.heading(context)),
                // const SizedBox(height: 6),
                Text(
                  'Sign in to continue your learning journey',
                  style: AppTextStyles.subtitle(context),
                ),
                const SizedBox(height: 18),
                _buildTextField(
                  label: 'Email',
                  hint: 'Enter your email',
                  controller: emailController,
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: _onEmailChanged,
                ),
                const SizedBox(height: 18),
                _buildTextField(
                  label: 'Password',
                  hint: 'Enter your password',
                  controller: passwordController,
                  obscureText: !_isPasswordVisible,
                  errorText: _passwordError,
                  suffixIcon: IconButton(
                    icon: HugeIcon(
                      icon:
                          _isPasswordVisible
                              ? HugeIcons.strokeRoundedView
                              : HugeIcons.strokeRoundedViewOffSlash,
                      color: AppColors.subtitle,
                      size: 20,
                    ),
                    onPressed:
                        () => setState(
                          () => _isPasswordVisible = !_isPasswordVisible,
                        ),
                  ),
                  onChanged: _validatePasswordInput,
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _isLoading ? null : _login,
                    child:
                        _isLoading
                            ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                            : Text(
                              'Sign In',
                              style: AppTextStyles.button(context),
                            ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        thickness: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(
                        'OR CONTINUE WITH',
                        style: AppTextStyles.subtitle(context),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        thickness: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton.icon(
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedGoogle,
                      color: Theme.of(context).colorScheme.primary,
                      size: 22,
                    ),
                    label: Text(
                      'Google',
                      style: AppTextStyles.outlinedButton(context),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      backgroundColor: Theme.of(context).cardColor,
                    ),
                    onPressed: _isLoading ? null : _googleSignIn,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _showForgotPasswordDialog,
                    child: Text(
                      'Forgot Password?',
                      style: AppTextStyles.link(context),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: AppTextStyles.subtitle(context),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignupPage_UI(),
                          ),
                        );
                      },
                      child: Text(
                        'Sign up',
                        style: AppTextStyles.link(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


