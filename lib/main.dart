import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

String myName = 'Mera Naam';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Easy Chat PK',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text('Easy Chat PK', style: TextStyle(color: Colors.white)),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) async {
                if (value == 'profile') {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                  setState(() {});
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'profile', child: Text('Profile')),
              ],
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [Tab(text: 'CHATS'), Tab(text: 'STATUS'), Tab(text: 'CALLS')],
          ),
        ),
        body: const TabBarView(children: [ChatsTab(), StatusTab(), CallsTab()]),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF25D366),
          onPressed: () {},
          child: const Icon(Icons.message, color: Colors.white),
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final nameController = TextEditingController(text: myName);
  final aboutController = TextEditingController(text: myAbout);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: const Text('Profile', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const CircleAvatar(radius: 55, backgroundColor: Color(0xFF25D366), child: Icon(Icons.person, size: 60, color: Colors.white)),
          const SizedBox(height: 25),
          TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Apna naam', border: OutlineInputBorder())),
          const SizedBox(height: 15),
          TextField(controller: aboutController, decoration: const InputDecoration(labelText: 'About', border: OutlineInputBorder())),
          const SizedBox(height: 25),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
            onPressed: () {
              myName = nameController.text;
              myAbout = aboutController.text;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile save ho gaya')));
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}

class ChatsTab extends StatelessWidget {
  const ChatsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final chats = [
      ['Ahmed Bro', 'Assalam o Alaikum', '10:30 AM'],
      ['Ali', 'Call kar lo', '9:15 AM'],
      ['Family Group', 'Khana kha liya?', 'Kal'],
    ];
    return ListView.builder(
      itemCount: chats.length,
      itemBuilder: (context, i) => ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xFF25D366), child: Icon(Icons.person, color: Colors.white)),
        title: Text(chats[i][0], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(chats[i][1]),
        trailing: Text(chats[i][2], style: const TextStyle(color: Colors.green)),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(name: chats[i][0]))),
      ),
    );
  }
}

class StatusTab extends StatefulWidget {
  const StatusTab({super.key});
  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  void addStatus() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Apna Status Likho'),
        content: TextField(controller: controller, decoration: const InputDecoration
