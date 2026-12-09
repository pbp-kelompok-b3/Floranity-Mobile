import 'package:flutter/material.dart';

Future<bool> confirmDiscardChanges(BuildContext context, String message) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Buang perubahan?'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buang'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Lanjut mengedit'),
            ),
          ],
        ),
      ) ??
      false;
}
