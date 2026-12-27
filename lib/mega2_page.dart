import 'package:flutter/material.dart';

class Mega2Page extends StatefulWidget {
  const Mega2Page({super.key});
  @override
  State<Mega2Page> createState() => _Mega2PageState();
}

class _Mega2PageState extends State<Mega2Page> {
  bool dark = false;
  String name = 'Mera Naam';
  double font = 16;
  Color wall = const Color(0xFFE0F2F1);
  Color avatar = Colors.teal;

  void editName() {
    final c = TextEditingController(text: name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Profile Name'),
        content: TextField(controller: c),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => name = c.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = dark ? Colors.white : Colors.black;
    return Scaffold(
      backgroundColor: dark ? Colors.black : wall,
      appBar: AppBar(
        title: const Text('Mega Features'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: GestureDetector(
              onTap: () => setState(() {
                avatar = avatar == Colors.teal ? Colors.purple : Colors.teal;
              }),
              child: CircleAvatar(
                radius: 40,
                backgroundColor: avatar,
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 32, color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(name, style: TextStyle(fontSize: font + 4, color: textColor)),
          ),
          Center(
            child: TextButton(onPressed: editName, child: const Text('Name Change Karo')),
          ),
          SwitchListTile(
            title: Text('Dark Mode', style: TextStyle(color: textColor, fontSize: font)),
            value: dark,
            onChanged: (v) => setState(() => dark = v),
          ),
          const SizedBox(height: 10),
          Text('Chat Wallpaper', style: TextStyle(color: textColor, fontSize: font)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final c in [const Color(0xFFE0F2F1), const Color(0xFFFFF3E0), const Color(0xFFFCE4EC), const Color(0xFFE3F2FD)])
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () => setState(() => wall = c),
                    child: CircleAvatar(backgroundColor: c, radius: 22),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Font Size: ${font.toInt()}', style: TextStyle(color: textColor, fontSize: font)),
          Slider(
            value: font,
            min: 12,
            max: 24,
            onChanged: (v) => setState(() => font = v),
          ),
          Text('Ye preview hai bro 👋', style: TextStyle(color: textColor, fontSize: font)),
        ],
      ),
    );
  }
}
