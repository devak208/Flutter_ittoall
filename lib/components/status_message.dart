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
    if (message.isEmpty) {
      return SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSuccess ? Colors.green[50] : Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSuccess ? const Color.fromARGB(255, 114, 121, 114) : Colors.blue,
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isSuccess ? const Color.fromARGB(255, 77, 78, 77) : Colors.blue[800],
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
