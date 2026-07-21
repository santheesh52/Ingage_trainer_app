import 'package:flutter/material.dart';

class UploadCard extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const UploadCard({super.key, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: const Icon(Icons.camera_alt),
        onTap: onTap,
      ),
    );
  }
}
