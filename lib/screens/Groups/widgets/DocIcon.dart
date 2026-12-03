import 'package:flutter/material.dart';

class DocIcon extends StatelessWidget {
  final String ext;
  final double fontScale;
  const DocIcon({super.key, required this.ext, required this.fontScale});

  @override
  Widget build(BuildContext context) {
    final lower = ext.toLowerCase();
    IconData icon;
    Color bg;
    if (["pdf"].contains(lower)) {
      icon = Icons.picture_as_pdf_rounded;
      bg = Colors.red;
    } else if (["doc", "docx"].contains(lower)) {
      icon = Icons.description_rounded;
      bg = Colors.blue;
    } else if (["xls", "xlsx", "csv"].contains(lower)) {
      icon = Icons.grid_on_rounded;
      bg = Colors.green;
    } else if (["ppt", "pptx"].contains(lower)) {
      icon = Icons.slideshow_rounded;
      bg = Colors.deepOrange;
    } else if (["png", "jpg", "jpeg", "gif", "webp"].contains(lower)) {
      icon = Icons.image_rounded;
      bg = Colors.purple;
    } else {
      icon = Icons.insert_drive_file_rounded;
      bg = Colors.grey;
    }
    return Container(
      width: 44 * fontScale,
      height: 44 * fontScale,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: Colors.white, size: 24 * fontScale),
    );
  }
}
