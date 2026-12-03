import 'package:flutter/material.dart';
import '../utils/AppConstants.dart';

class NeumorphicTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final IconData icon;
  final String? errorText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final bool isValid;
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
    required this.isValid,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final greenTick =
        isValid ? const Icon(Icons.check_circle, color: Colors.green) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          onChanged: onChanged,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.grey),
            labelText: labelText,
            labelStyle: AppTextStyles.label(
              context,
            ).copyWith(color: Colors.grey),
            suffixIcon: suffixIcon ?? greenTick,
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black54, width: 1),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4A90E2), width: 2),
            ),
            errorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.red, width: 2),
            ),
            focusedErrorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.red, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 0,
              vertical: 12,
            ),
          ),
          style: AppTextStyles.input(context).copyWith(fontSize: 14),
        ),
        if (errorText != null && errorText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5, left: 0),
            child: Text(
              errorText!,
              style: AppTextStyles.error(context).copyWith(fontSize: 12),
            ),
          ),
      ],
    );
  }
}

