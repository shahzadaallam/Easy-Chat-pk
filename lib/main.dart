import 'package:flutter/material.dart';
import 'main.dart';

class Mega2Page extends StatefulWidget {
  Mega2Page({super.key});
  State<Mega2Page> createState() => _Mega2PageState();
}

class _Mega2PageState extends State<Mega2Page> {
  final List<Color> colors = [
    Colors.white, Colors.amber.shade100, Colors.green.shade100,
    Colors.blue.shade100, Colors.pink.shade100, Colors.grey.shade900,
  ];

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mega Features')),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text('Dark Mode'),
            secondary: Icon(Icons.dark_mode),
            value: darkMode.value,
            onChanged: (v) => setState(() => darkMode.value = v),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.text_fields),
            title: Text('Font Size: ${fontSize.toInt()}'),
          ),
          Slider(
            value: fontSize, min: 12, max: 24, divisions: 12,
            label: '${fontSize.toInt()}',
            onChanged: (v) => setState(() => fontSize = v),
          ),
          Text('Assalam o Alaikum! Ye font ka preview hai.',
              style: TextStyle(fontSize: fontSize)),
          Divider(),
          ListTile(
            leading: Icon(Icons.wallpaper),
            title: Text('Chat Wallpaper'),
          ),
          Wrap(
            spacing: 12,
            children: List.generate(colors.length, (i) {
              return GestureDetector(
                onTap: () => setState(() => wallpaper = i),
                child: Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: colors[i], shape: BoxShape.circle,
                    border: Border.all(
                      color: wallpaper == i ? Colors.teal : Colors.grey,
                      width: wallpaper == i ? 4 : 1,
                    ),
                  ),
                  child: wallpaper == i
                      ? Icon(Icons.check, color: Colors.teal) : null,
                ),
              );
            }),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(Icons.check),
            label: Text('Done'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
