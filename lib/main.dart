import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

String myName = 'Mera Naam';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';
ValueNotifier<bool> darkMode = ValueNotifier(false);

List<List<String>> allChats = [
  ['Ahmed Bro', 'Assalam o Alaikum', '10:30 AM', '2'],
  ['Ali', 'Call kar lo', '9:15 AM', '1'],
  ['Family Group', 'Khana kha liya?', 'Kal', '5'],
];

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      builder: (context, isDark, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode:
              isDark ? ThemeMode.dark : ThemeMode.light,
          home: HomePage(),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  void addContact() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text('Naya Contact'),
          content: TextField(
            controller: c,
            decoration: InputDecoration(
              hintText: 'Dost ka naam likho',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (c.text.trim().isNotEmpty) {
                  setState(() {
                    allChats.insert(0, [
                      c.text.trim(),
                      'Chat shuru karo',
                      'Abhi',
                      '0',
                    ]);
                  });
                }
                Navigator.pop(context);
              },
              child: Text('Add Karo'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Color(0xFF075E54),
          title: Text(
            'Easy Chat PK',
            style: TextStyle(color: Colors.white),
          ),
          actions: [
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                if (v == 'd') {
                  darkMode.value = !darkMode.value;
                } else {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfilePage(),
                    ),
                  );
                  setState(() {});
               
