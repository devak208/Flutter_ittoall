import 'package:flutter/material.dart';

class ConfirmPasswordInputField extends StatefulWidget {
  final TextEditingController controller;
  final TextEditingController passwordController;
  final String? Function(String?)? validator;
  final Function(String)? onChanged;

  const ConfirmPasswordInputField({
    Key? key,
    required this.controller,
    required this.passwordController,
    this.validator,
    this.onChanged,
  }) : super(key: key);

  @override
  _ConfirmPasswordInputFieldState createState() => _ConfirmPasswordInputFieldState();
}

class _ConfirmPasswordInputFieldState extends State<ConfirmPasswordInputField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    // Theme colors from home screen
    const Color primaryColor = Color(0xFF2D3748);
    const Color textSecondary = Color(0xFF718096);
    const Color borderColor = Color(0xFFE2E8F0);
    const Color errorColor = Color(0xFFE53E3E);
    
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscureText,
      onChanged: widget.onChanged,
      cursorColor: primaryColor,
      decoration: InputDecoration(
        hintText: 'Confirm your password',
        hintStyle: TextStyle(color: textSecondary),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: errorColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: IconButton(
          icon: Icon(
            _obscureText ? Icons.visibility : Icons.visibility_off,
            color: textSecondary,
          ),
          onPressed: () {
            setState(() {
              _obscureText = !_obscureText;
            });
          },
        ),
      ),
      style: TextStyle(
        color: Color(0xFF2D3748),
        fontSize: 16,
      ),
      validator: widget.validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != widget.passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
    );
  }
}
