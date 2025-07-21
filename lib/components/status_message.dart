import 'package:flutter/material.dart';

class StatusMessage extends StatelessWidget {
  final String message;
  final bool isSuccess;

  const StatusMessage({
    Key? key,
    required this.message,
    this.isSuccess = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Theme colors from home screen
    const Color successColor = Color(0xFF48BB78);
    const Color errorColor = Color(0xFFE53E3E);
    
    if (message.isEmpty) {
      return SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSuccess ? successColor.withOpacity(0.1) : errorColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSuccess ? successColor.withOpacity(0.5) : errorColor.withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isSuccess ? successColor.withOpacity(0.2) : errorColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSuccess ? Icons.check : Icons.error_outline,
              color: isSuccess ? successColor : errorColor,
              size: 20,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isSuccess ? successColor.withOpacity(0.8) : errorColor.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
