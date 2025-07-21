import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:io';

// Define theme colors to match home screen
const Color primaryColor = Color(0xFF2D3748);
const Color accentColor = Color(0xFF4A5568);
const Color backgroundColor = Color(0xFFF7FAFC);
const Color cardColor = Colors.white;
const Color textPrimary = Color(0xFF2D3748);
const Color textSecondary = Color(0xFF718096);
const Color borderColor = Color(0xFFE2E8F0);
const Color successColor = Color(0xFF48BB78);
const Color errorColor = Color(0xFFE53E3E);

// Convert to StatefulWidget
class ShareDialog extends StatefulWidget {
  final Uint8List pdfBytes;
  final String fileName;

  const ShareDialog({
    super.key,
    required this.pdfBytes,
    required this.fileName,
  });

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Share Invoice',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: textPrimary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildShareOption(
              context,
              icon: Icons.share,
              title: 'Share',
              subtitle: 'Share via any app',
              onTap: () => _shareFile(context),
            ),
            _buildShareOption(
              context,
              icon: FontAwesomeIcons.whatsapp,
              title: 'WhatsApp',
              subtitle: 'Share directly to WhatsApp',
              onTap: () => _shareToWhatsApp(context),
            ),
            _buildShareOption(
              context,
              icon: Icons.download,
              title: 'Download',
              subtitle: 'Save to device',
              onTap: () => _downloadFile(context),
            ),
            _buildShareOption(
              context,
              icon: Icons.visibility,
              title: 'View',
              subtitle: 'Open PDF',
              onTap: () => _viewFile(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: primaryColor),
      title: Text(title, style: const TextStyle(color: textPrimary, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(color: textSecondary)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      hoverColor: backgroundColor,
    );
  }

  Future<void> _shareFile(BuildContext context) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${widget.fileName}');
      await file.writeAsBytes(widget.pdfBytes);

      if (!mounted) return;
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice',
      );
      
      // Remove this line to prevent auto-closing
      // Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(context, 'Error sharing file: $e');
    }
  }

  Future<void> _shareToWhatsApp(BuildContext context) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${widget.fileName}');
      await file.writeAsBytes(widget.pdfBytes);

      if (!mounted) return;
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice',
      );
      
      // Remove this line to prevent auto-closing
      // Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(context, 'Error sharing to WhatsApp: $e');
    }
  }

  Future<void> _downloadFile(BuildContext context) async {
    try {
      // Try to get the downloads directory first
      Directory? downloadsDir;
      
      try {
        // For Android and iOS
        downloadsDir = await getDownloadsDirectory();
      } catch (e) {
        // Fallback to external storage
        downloadsDir = await getExternalStorageDirectory();
      }
      
      if (!mounted) return;
      
      if (downloadsDir == null) {
        _showErrorSnackBar(context, 'Could not access downloads directory');
        return;
      }

      final file = File('${downloadsDir.path}/${widget.fileName}');
      await file.writeAsBytes(widget.pdfBytes);

      if (!mounted) return;
      
      // Only show the user-friendly message
      _showSuccessSnackBar(context, 'PDF downloaded successfully');
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(context, 'Error downloading file: $e');
    }
  }

  Future<void> _viewFile(BuildContext context) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${widget.fileName}');
      await file.writeAsBytes(widget.pdfBytes);

      final result = await OpenFile.open(file.path);
      
      if (!mounted) return;
      if (result.type != ResultType.done) {
        _showErrorSnackBar(context, 'Could not open file: ${result.message}');
      }

      // Remove this line to prevent auto-closing
      // Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(context, 'Error viewing file: $e');
    }
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}