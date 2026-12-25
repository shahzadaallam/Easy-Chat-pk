import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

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

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text('Easy Chat PK', style: TextStyle(color: Colors.white)),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'CHATS'),
              Tab(text: 'STATUS'),
              Tab(text: 'CALLS'),
            ],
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
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF25D366),
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(chats[i][0], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(chats[i][1]),
        trailing: Text(chats[i][2], style: const TextStyle(color: Colors.green)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(name: chats[i][0])),
        ),
      ),
    );
  }
}

class StatusTab extends StatelessWidget {
  const StatusTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        ListTile(
          leading: CircleAvatar(backgroundColor: Color(0xFF25D366), child: Icon(Icons.add, color: Colors.white)),
          title: Text('My Status', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('Tap to add status update'),
        ),
        Divider(),
        ListTile(
          leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
          title: Text('Ahmed Bro'),
          subtitle: Text('10 minutes ago'),
        ),
        ListTile(
          leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
          title: Text('Ali'),
          subtitle: Text('1 hour ago'),
        ),
      ],
    );
  }
}

class CallsTab extends StatelessWidget {
  const CallsTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        ListTile(
          leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
          title: Text('Ahmed Bro'),
          subtitle: Text('Today, 10:30 AM'),
          trailing: Icon(Icons.call, color: Color(0xFF075E54)),
        ),
        ListTile(
          leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
          title: Text('Ali'),
          subtitle: Text('Yesterday, 9:15 PM'),
          trailing: Icon(Icons.videocam, color: Color(0xFF075E54)),
        ),
      ],
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String name;
  const ChatScreen({super.key, required this.name});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<String> messages = ['Assalam o Alaikum', 'Walaikum Assalam, kya haal hai?'];
  final TextEditingController controller = TextEditingController();

  void send() {
    if (controller.text.trim().isEmpty) return;
    setState(() => messages.add(controller.text.trim()));
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: Text(widget.name, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) => Align(
                alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: i.isEven ? Colors.white : const Color(0xFFDCF8C6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(messages[i]),
                ),
              ),
            ),
          ),
          Padding(
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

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

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text('Easy Chat PK', style: TextStyle(color: Colors.white)),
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

class StatusTab extends StatelessWidget {
  const StatusTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(children: const [
      ListTile(
        leading: CircleAvatar(backgroundColor: Color(0xFF25D366), child: Icon(Icons.add, color: Colors.white)),
        title: Text('My Status', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Tap to add status update'),
      ),
      Divider(),
      ListTile(
        leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
        title: Text('Ahmed Bro'), subtitle: Text('10 minutes ago'),
      ),
      ListTile(
        leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
        title: Text('Ali'), subtitle: Text('1 hour ago'),
      ),
    ]);
  }
}

class CallsTab extends StatelessWidget {
  const CallsTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(children: const [
      ListTile(
        leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
        title: Text('Ahmed Bro'), subtitle: Text('Today, 10:30 AM'),
        trailing: Icon(Icons.call, color: Color(0xFF075E54)),
      ),
      ListTile(
        leading: CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.person, color: Colors.white)),
        title: Text('Ali'), subtitle: Text('Yesterday, 9:15 PM'),
        trailing: Icon(Icons.videocam, color: Color(0xFF075E54)),
      ),
    ]);
  }
}

class Msg {
  final String text;
  final bool isMe;
  Msg(this.text, this.isMe);
}

class ChatScreen extends StatefulWidget {
  final String name;
  const ChatScreen({super.key, required this.name});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Msg> messages = [
    Msg('Assalam o Alaikum', false),
    Msg('Walaikum Assalam, kya haal hai?', true),
  ];
  final TextEditingController controller = TextEditingController();

  void send() {
    if (controller.text.trim().isEmpty) return;
    setState(() => messages.add(Msg(controller.text.trim(), true)));
    controller.clear();
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => messages.add(Msg('Theek hun bro, tum sunao?', false)));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: Text(widget.name, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: messages.length,
            itemBuilder: (context, i) => Align(
              alignment: messages[i].isMe ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: messages[i].isMe ? const Color(0xFFDCF8C6) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(messages[i].text),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(hintText: 'Message likho...', border: OutlineInputBorder()),
              ),
            ),
            IconButton(onPressed: send, icon: const Icon(Icons.send, color: Color(0xFF075E54))),
          ]),
        ),
      ]),
    );
  }
}
