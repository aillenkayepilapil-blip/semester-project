import 'package:flutter/material.dart';

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed; // null = disabled

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: ElevatedButton(onPressed: onPressed, child: Text(label)),
      );
}
