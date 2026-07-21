import 'package:flutter/material.dart';

class CustomLoader extends StatelessWidget {
  final String? message;

  const CustomLoader({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(
              message!,
              style: const TextStyle(fontSize: 14),
            )
          ]
        ],
      ),
    );
  }
}
