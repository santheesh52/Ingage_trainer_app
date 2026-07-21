import 'package:flutter/material.dart';

class LocationInfoWidget extends StatelessWidget {
  final Map<String, dynamic> data;

  const LocationInfoWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('📍 ${data['address']}'),
        Text('🌐 ${data['lat']}, ${data['lng']}'),
        Text('🕒 ${data['time']}'),
      ],
    );
  }
}
