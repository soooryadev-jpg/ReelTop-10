import 'package:flutter/material.dart';

class CastDeviceSheet extends StatefulWidget {
  final Function(String) onDeviceSelected;

  const CastDeviceSheet({super.key, required this.onDeviceSelected});

  @override
  State<CastDeviceSheet> createState() => _CastDeviceSheetState();
}

class _CastDeviceSheetState extends State<CastDeviceSheet> {
  bool _isScanning = true;
  List<String> _devices = [];

  @override
  void initState() {
    super.initState();
    // Simulate Scanning Delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _devices = [
            "Living Room TV (Samsung)",
            "Bedroom TV (LG WebOS)",
            "Office Chromecast",
            "Sony Bravia 4K"
          ];
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Cast to device",
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          
          if (_isScanning)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Colors.red),
                    SizedBox(height: 10),
                    Text("Searching for devices...", style: TextStyle(color: Colors.white70))
                  ],
                ),
              ),
            )
          else
            ..._devices.map((device) => ListTile(
              leading: const Icon(Icons.tv, color: Colors.white),
              title: Text(device, style: const TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                widget.onDeviceSelected(device);
              },
            )).toList(),
            
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

// Helper to show the sheet
void showCastSheet(BuildContext context, Function(String) onConnected) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CastDeviceSheet(onDeviceSelected: onConnected),
  );
}
