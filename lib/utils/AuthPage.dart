import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_neumorphic_plus/flutter_neumorphic.dart';

import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';

import 'package:study_sphere_1/screens/Authentication/SignupPageUI.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  _AuthPageState createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  Future<void> _login() async {
    if (_validateEmail(emailController.text.trim()) != null ||
        _validatePassword(passwordController.text.trim()) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please correct the input fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );
      if (!userCredential.user!.emailVerified) {
        await userCredential.user!.sendEmailVerification();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please verify your email before logging in.'),
            ),
          );
        }
      } else {
        // Update streak on successful login
        final appDataProvider = Provider.of<AppDataProvider>(
          context,
          listen: false,
        );
        await appDataProvider.updateStreak(didStudyToday: true);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Login successful!')));
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const AuthCheck()),
          );
        }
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

      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);
      if (!userCredential.user!.emailVerified) {
        await userCredential.user!.sendEmailVerification();
      }
      // Update streak on successful Google login
      final appDataProvider = Provider.of<AppDataProvider>(
        context,
        listen: false,
      );
      await appDataProvider.updateStreak(didStudyToday: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Signed in with Google! Please verify your email if needed.',
            ),
          ),
        );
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

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final padding = screenSize.width * 0.05;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue[500]!, Colors.blue[100]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Neumorphic(
                style: NeumorphicStyle(
                  depth: 8,
                  intensity: 0.6,
                  boxShape: NeumorphicBoxShape.roundRect(
                    BorderRadius.circular(20),
                  ),
                ),
                child: Container(
                  width: screenSize.width * 0.9,
                  padding: EdgeInsets.all(padding * 1.5),
                  color: Colors.grey[100],
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Login to Study Sphere',
                        style: AppTextStyles.heading(context).copyWith(
                          fontSize: screenSize.width * 0.08,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: padding),
                      NeumorphicTextField(
                        controller: emailController,
                        labelText: 'Email',
                        icon: Icons.email,
                        errorText: _validateEmail(emailController.text),
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (value) => setState(() {}),
                      ),
                      SizedBox(height: padding * 0.5),
                      NeumorphicTextField(
                        controller: passwordController,
                        labelText: 'Password',
                        icon: Icons.lock,
                        errorText: _validatePassword(passwordController.text),
                        obscureText: !_isPasswordVisible,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.blue,
                          ),
                          onPressed:
                              () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible,
                              ),
                        ),
                        onChanged: (value) => setState(() {}),
                      ),
                      SizedBox(height: padding * 1.5),
                      _isLoading
                          ? const CircularProgressIndicator()
                          : Column(
                            children: [
                              AnimatedScaleButton(
                                text: 'Login',
                                onPressed: _login,
                                color: Colors.blue[700]!,
                              ),
                              SizedBox(height: padding),
                              Text(
                                'or',
                                style: AppTextStyles.muted(
                                  context,
                                ).copyWith(fontSize: 14),
                              ),
                              SizedBox(height: padding),
                              AnimatedScaleButton(
                                text: 'Sign in with Google',
                                onPressed: _googleSignIn,
                                color: Colors.red[600]!,
                                icon: Icons.g_mobiledata,
                              ),
                            ],
                          ),
                      SizedBox(height: padding),
                      TextButton(
                        onPressed: () {
                          if (context.mounted) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignupPage_UI(),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Don’t have an account? Sign Up',
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(fontSize: screenSize.width * 0.04),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NeumorphicTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final IconData icon;
  final String? errorText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Function(String) onChanged;

  const NeumorphicTextField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.icon,
    this.errorText,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Neumorphic(
      style: NeumorphicStyle(
        depth: -4,
        intensity: 0.8,
        boxShape: NeumorphicBoxShape.roundRect(BorderRadius.circular(10)),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.blue[700]),
          labelText: labelText,
          errorText: errorText,
          border: InputBorder.none,
          filled: true,
          fillColor: Colors.grey[200],
          suffixIcon: suffixIcon,
          contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        ),
        keyboardType: keyboardType,
        obscureText: obscureText,
        onChanged: onChanged,
      ),
    );
  }
}

class AnimatedScaleButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final Color color;
  final IconData? icon;

  const AnimatedScaleButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.color,
    this.icon,
  });

  @override
  _AnimatedScaleButtonState createState() => _AnimatedScaleButtonState();
}

class _AnimatedScaleButtonState extends State<AnimatedScaleButton> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.95),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _scale = 1.0),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 100),
        child: NeumorphicButton(
          onPressed: widget.onPressed,
          style: NeumorphicStyle(
            color: widget.color,
            depth: 8,
            intensity: 0.6,
            boxShape: NeumorphicBoxShape.roundRect(BorderRadius.circular(15)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Colors.white, size: 24),
                const SizedBox(width: 10),
              ],
              Text(
                widget.text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


