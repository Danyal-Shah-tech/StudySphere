import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hugeicons/hugeicons.dart';
import 'dart:async';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:study_sphere_1/screens/Authentication/LoginPageUI.dart';
import 'package:study_sphere_1/screens/Authentication/EmailValidator.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SignupPage_UI extends StatefulWidget {
  const SignupPage_UI({super.key});

  @override
  _SignupPageState createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage_UI> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;

  Timer? _emailDebounce;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Full Name is required';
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

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (!RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_])[A-Za-z\d\W_]{8,}$',
    ).hasMatch(value)) {
      return 'Password must include lowercase, uppercase, digit & symbol, min 8 chars';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != passwordController.text) return 'Passwords do not match';
    return null;
  }

  void _validatePasswordInput(String value) {
    setState(() {
      _passwordError = _validatePassword(value);
      _confirmPasswordError = _validateConfirmPassword(
        confirmPasswordController.text,
      );
    });
  }

  void _validateConfirmPasswordInput(String value) {
    setState(() {
      _confirmPasswordError = _validateConfirmPassword(value);
    });
  }

  void _validateNameInput(String value) {
    setState(() {
      _nameError = _validateName(value);
    });
  }

  Future<void> _signup() async {
    final nameErr = _validateName(nameController.text.trim());
    final passwordErr = _validatePassword(passwordController.text.trim());
    final confirmPasswordErr = _validateConfirmPassword(
      confirmPasswordController.text.trim(),
    );
    if (nameErr != null ||
        _emailError != null ||
        passwordErr != null ||
        confirmPasswordErr != null) {
      setState(() {
        _nameError = nameErr;
        _passwordError = passwordErr;
        _confirmPasswordError = confirmPasswordErr;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please correct the input fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      await userCredential.user?.updateDisplayName(nameController.text.trim());

      // Check if email is admin email
      String userRole = 'student';
      const adminEmails = ['admin@studysphere.com'];
      if (adminEmails.contains(emailController.text.trim())) {
        userRole = 'admin';
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'displayName': nameController.text.trim(),
            'email': emailController.text.trim(),
            'status': 'active',
            'role': userRole, // Set role based on email
            'joined':
                userCredential.user?.metadata.creationTime?.toIso8601String() ??
                DateTime.now().toIso8601String(),
          });

      await userCredential.user?.sendEmailVerification();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Signup successful! Please verify your email.'),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage_UI()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Signup failed: ${e.message}';
      if (e.code == 'email-already-in-use') {
        errorMessage = 'This email is already in use.';
      } else if (e.code == 'weak-password') {
        errorMessage = 'Password is too weak.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address.';
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );

      // Check if email is admin email
      String userRole = 'student';
      const adminEmails = ['admin@studysphere.com'];
      if (adminEmails.contains(googleUser.email)) {
        userRole = 'admin';
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'displayName': googleUser.displayName,
            'email': googleUser.email,
            'status': 'active',
            'role': userRole, // Set role based on email
            'joined':
                userCredential.user?.metadata.creationTime?.toIso8601String() ??
                DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Signed in with Google!')));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardPage1(user: userCredential.user!),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-In failed: ${e.toString()}')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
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
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          // Make card more compact and centered, but responsive
          final cardWidth =
              screenWidth < 400
                  ? screenWidth * 0.98
                  : screenWidth < 600
                  ? screenWidth * 0.80
                  : 380.0;
          final horizontalPadding =
              screenWidth < 400
                  ? 8.0
                  : screenWidth < 600
                  ? 20.0
                  : 32.0;
          final verticalPadding =
              screenWidth < 400
                  ? 12.0
                  : screenWidth < 600
                  ? 20.0
                  : 32.0;
          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                vertical: verticalPadding,
                horizontal: horizontalPadding,
              ),
              child: Container(
                width: cardWidth,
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
                padding: EdgeInsets.symmetric(
                  vertical: verticalPadding,
                  horizontal: horizontalPadding,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/Favicon.png', // <-- Use your actual logo path here
                      height: 140,
                    ),
                    // const CircleAvatar(
                    //   radius: 36,
                    //   backgroundColor: AppColors.primary,
                    //   child: Icon(Icons.person, color: Colors.white, size: 38),
                    // ),
                    //const SizedBox(height: 16),
                    Text(
                      'Join StudySphere',
                      style: AppTextStyles.heading(context),
                    ),
                    const SizedBox(height: 4),
                    // const Text(
                    //   'Create your account to get started',
                    //   style: AppTextStyles.subtitle,
                    // ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      controller: nameController,
                      errorText: _nameError,
                      onChanged: (v) => _validateNameInput(v.trim()),
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      label: 'Email',
                      hint: 'Enter your email',
                      controller: emailController,
                      errorText: _emailError,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: _onEmailChanged,
                    ),
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 10),
                    _buildTextField(
                      label: 'Confirm Password',
                      hint: 'Confirm your password',
                      controller: confirmPasswordController,
                      obscureText: !_isConfirmPasswordVisible,
                      errorText: _confirmPasswordError,
                      suffixIcon: IconButton(
                        icon: HugeIcon(
                          icon:
                              _isConfirmPasswordVisible
                                  ? HugeIcons.strokeRoundedView
                                  : HugeIcons.strokeRoundedViewOffSlash,
                          color: AppColors.subtitle,
                          size: 20,
                        ),
                        onPressed:
                            () => setState(
                              () =>
                                  _isConfirmPasswordVisible =
                                      !_isConfirmPasswordVisible,
                            ),
                      ),
                      onChanged: _validateConfirmPasswordInput,
                    ),
                    const SizedBox(height: 16),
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
                        onPressed: _isLoading ? null : _signup,
                        child:
                            _isLoading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : Text(
                                  'Create Account',
                                  style: AppTextStyles.button(context),
                                ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(
                            thickness: 1,
                            color: AppColors.divider,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            'OR CONTINUE WITH',
                            style: AppTextStyles.subtitle(context),
                          ),
                        ),
                        const Expanded(
                          child: Divider(
                            thickness: 1,
                            color: AppColors.divider,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: AppTextStyles.subtitle(context),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginPage_UI(),
                              ),
                            );
                          },
                          child: Text(
                            'Sign in',
                            style: AppTextStyles.link(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


