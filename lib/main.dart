import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

String myName = 'Mera Naam';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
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
          backgroundColor: Color(0xFF075E54),
          title: Text(
            'Easy Chat PK',
            style: TextStyle(color: Colors.white),
          ),
          actions: [
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfilePage(),
                  ),
                );
                setState(() {});
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'p',
                  child: Text('Profile'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'CHATS'),
              Tab(text: 'STATUS'),
              Tab(text: 'CALLS'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ChatsTab(),
            StatusTab(),
            CallsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Color(0xFF25D366),
          onPressed: () {},
          child: Icon(Icons.message, color: Colors.white),
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final n = TextEditingController(text: myName);
  final a = TextEditingController(text: myAbout);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text(
          'Profile',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: Color(0xFF25D366),
              child: Icon(
                Icons.person,
                size: 60,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 25),
            TextField(
              controller: n,
              decoration: InputDecoration(
                labelText: 'Apna naam',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 15),
            TextField(
              controller: a,
              decoration: InputDecoration(
                labelText: 'About',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 25),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF075E54),
              ),
              onPressed: () {
                myName = n.text;
                myAbout = a.text;
                Navigator.pop(context);
              },
              child: Text(
                'Save',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final chats = [
      ['Ahmed Bro', 'Assalam o Alaikum', '10:30 AM'],
      ['Ali', 'Call kar lo', '9:15 AM'],
      ['Family Group', 'Khana kha liya?', 'Kal'],
    ];
    return ListView.builder(
      itemCount: chats.length,
      itemBuilder: (context, i) {
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Color(0xFF25D366),
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text(
            chats[i][0],
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(chats[i][1]),
          trailing: Text(
            chats[i][2],
            style: TextStyle(color: Colors.green),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(name: chats[i][0]),
              ),
            );
          },
        );
      },
    );
  }
}

class StatusTab extends StatefulWidget {
  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  void addStatus() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text('Apna Status Likho'),
          content: TextField(
            controller: c,
            decoration: InputDecoration(
              hintText: 'Aaj ka din acha hai',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  myStatus = c.text;
                });
                Navigator.pop(context);
              },
              child: Text('Lagao'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Color(0xFF25D366),
            child: Icon(Icons.add, color: Colors.white),
          ),
          title: Text(
            myName,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(myStatus),
          onTap: addStatus,
        ),
        Divider(),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text('Ahmed Bro'),
          subtitle: Text('10 minutes ago'),
        ),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text('Ali'),
          subtitle: Text('1 hour ago'),
        ),
      ],
    );
  }
}

class CallsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text('Ahmed Bro'),
          subtitle: Text('Today, 10:30 AM'),
          trailing: Icon(Icons.call, color: Color(0xFF075E54)),
        ),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text('Ali'),
          subtitle: Text('Yesterday, 9:15 PM'),
          trailing: Icon(
            Icons.videocam,
            color: Color(0xFF075E54),
          ),
        ),
      ],
    );
  }
}

class Msg {
  final String text;
  final bool isMe;
  Msg(this.text, this.isMe);
}

class ChatScreen extends StatefulWidget {
  final String name;
  ChatScreen({required this.name});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Msg> messages = [
    Msg('Assalam o Alaikum', false),
    Msg('Walaikum Assalam, kya haal hai?', true),
  ];
  final TextEditingController controller =
      TextEditingController();

  void send() {
    if (controller.text.trim().isEmpty) return;
    setState(() {
      messages.add(Msg(controller.text.trim(), true));
    });
    controller.clear();
    Future.delayed(Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          messages.add(
            Msg('Theek hun bro, tum sunao?', false),
          );
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text(
          widget.name,
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                return Align(
                  alignment: messages[i].isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: EdgeInsets.symmetric(vertical: 4),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: messages[i].isMe
                          ? Color(0xFFDCF8C6)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(messages[i].text),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: 'Message likho...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: send,
                  icon: Icon(
                    Icons.send,
                    color: Color(0xFF075E54),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
