import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
String myName = 'Mera Naam';
String myPhone = '03404315758';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';
String myPhoto = '';
String appPin = '';
String lang = 'en';
double fontSize = 16;
int wallpaper = 0;
bool unlocked = false;
ValueNotifier<bool> darkMode = ValueNotifier(false);
const String dbUrl = 'https://easy-chat-pk-default-rtdb.firebaseio.com';

List<List<String>> allChats = [
  ['Dost', '03485213628', 'Chat shuru karo', 'Abhi'],
  ['Ahmed Bro', '', 'Assalam o Alaikum', '10:30 AM'],
  ['Ali', '', 'Call kar lo', '9:15 AM'],
  ['Family Group', '', 'Khana kha liya?', 'Kal'],
];
Set<String> pinned = {};
Set<String> muted = {};
Set<String> archived = {};
Set<String> blocked = {};
Set<String> starred = {};

String tr(String en, String ur) => lang == 'ur' ? ur : en;

Future<void> saveAll() async {
  final p = await SharedPreferences.getInstance();
  await p.setString('name', myName);
  await p.setString('phone', myPhone);
  await p.setString('about', myAbout);
  await p.setString('status', myStatus);
  await p.setString('photo', myPhoto);
  await p.setString('pin', appPin);
  await p.setString('lang', lang);
  await p.setDouble('font', fontSize);
  await p.setInt('wall', wallpaper);
  await p.setBool('dark', darkMode.value);
  await p.setString('chats', jsonEncode(allChats));
  await p.setStringList('pinned', pinned.toList());
  await p.setStringList('muted', muted.toList());
  await p.setStringList('archived', archived.toList());
  await p.setStringList('blocked', blocked.toList());
  await p.setStringList('starred', starred.toList());
}

Future<void> loadAll() async {
  final p = await SharedPreferences.getInstance();
  myName = p.getString('name') ?? myName;
  myPhone = p.getString('phone') ?? myPhone;
  myAbout = p.getString('about') ?? myAbout;
  myStatus = p.getString('status') ?? myStatus;
  myPhoto = p.getString('photo') ?? '';
  appPin = p.getString('pin') ?? '';
  lang = p.getString('lang') ?? 'en';
  fontSize = p.getDouble('font') ?? 16;
  wallpaper = p.getInt('wall') ?? 0;
  darkMode.value = p.getBool('dark') ?? false;
  final c = p.getString('chats');
  if (c != null) {
    allChats = (jsonDecode(c) as List)
        .map((e) => (e as List).map((x) => x.toString()).toList())
        .toList();
  }
  pinned = (p.getStringList('pinned') ?? []).toSet();
  muted = (p.getStringList('muted') ?? []).toSet();
  archived = (p.getStringList('archived') ?? []).toSet();
  blocked = (p.getStringList('blocked') ?? []).toSet();
  starred = (p.getStringList('starred') ?? []).toSet();
  unlocked = appPin.isEmpty;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAll();
  runApp(MyApp());
}

Future<String> httpGet(String path) async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse(dbUrl + path));
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  client.close();
  return body;
}

Future<void> httpSend(String method, String path, Object data) async {
  try {
    final client = HttpClient();
    final req = await client.openUrl(method, Uri.parse(dbUrl + path));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(data));
    final res = await req.close();
    await res.drain();
    client.close();
  } catch (e) {}
}

String roomFor(String name, String phone) {
  if (phone.isNotEmpty && myPhone.isNotEmpty) {
    final pair = [myPhone, phone]..sort();
    return pair[0] + '_' + pair[1];
  }
  return name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
}

Future<void> postMsg(String room, Map<String, dynamic> data) async {
  data['sender'] = myName;
  data['senderPhone'] = myPhone;
  data['time'] = DateTime.now().millisecondsSinceEpoch;
  data['seen'] = false;
  await httpSend('POST', '/chats/' + room + '.json', data);
}

Future<void> setOnline() async {
  if (myPhone.isEmpty) return;
  await httpSend('PUT', '/presence/' + myPhone + '.json', {
    'name': myName,
    'time': DateTime.now().millisecondsSinceEpoch,
  });
  await httpSend('PUT', '/users/' + myPhone + '.json', {
    'name': myName,
    'phone': myPhone,
    'about': myAbout,
    'photo': myPhoto,
    'time': DateTime.now().millisecondsSinceEpoch,
  });
}

Future<String> pickPhotoBase64() async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 600,
    imageQuality: 35,
  );
  if (file == null) return '';
  final bytes = await file.readAsBytes();
  return base64Encode(bytes);
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      builder: (context, isDark, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: unlocked
              ? HomePage()
              : LockPage(onUnlock: () => setState(() => unlocked = true)),
        );
      },
    );
  }
}

class LockPage extends StatefulWidget {
  final VoidCallback onUnlock;
  LockPage({required this.onUnlock});
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  final c = TextEditingController();

  Future<void> fingerprint() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: 'Easy Chat PK kholne ke liye fingerprint lagao',
      );
      if (ok) widget.onUnlock();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fingerprint nahi chala, PIN likho')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 70, color: Color(0xFF075E54)),
            SizedBox(height: 20),
            TextField(
              controller: c,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'PIN likho',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                if (c.text == appPin) {
                  widget.onUnlock();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Galat PIN')),
                  );
                }
              },
              child: Text('Unlock'),
            ),
            TextButton.icon(
              onPressed: fingerprint,
              icon: Icon(Icons.fingerprint),
              label: Text('Fingerprint se kholo'),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? timer;
  int lastIncoming = -1;

  @override
  void initState() {
    super.initState();
    setOnline();
    checkNotifications();
    timer = Timer.periodic(Duration(seconds: 8), (_) {
      setOnline();
      checkNotifications();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> checkNotifications() async {
    try {
      final body = await httpGet('/chats.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      int count = 0;
      String lastText = '';
      data.forEach((room, msgs) {
        if (room.contains(myPhone) && msgs is Map) {
          msgs.forEach((key, v) {
            if (v is Map && v['senderPhone'] != myPhone) {
              count++;
              lastText = (v['sender'] ?? '') + ': ' +
                  (v['type'] == 'text' ? (v['text'] ?? '') : 'naya message');
            }
          });
        }
      });
      if (lastIncoming >= 0 && count > lastIncoming && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🔔 ' + lastText)),
        );
      }
      lastIncoming = count;
    } catch (e) {}
  }

  void addContact(bool isGroup) {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text(isGroup ? 'Naya Group' : 'Naya Contact'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameC,
                decoration: InputDecoration(
                  hintText: isGroup ? 'Group ka naam' : 'Dost ka naam',
                ),
              ),
              if (!isGroup)
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(hintText: 'Number 03xxxxxxxxx'),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
            TextButton(
              onPressed: () async {
                if (nameC.text.trim().isNotEmpty) {
                  setState(() {
                    allChats.insert(0, [
                      nameC.text.trim(),
                      phoneC.text.trim(),
                      'Chat shuru karo',
                      'Abhi',
                    ]);
                  });
                  saveAll();
                  if (isGroup) {
                    await httpSend(
                        'PUT',
                        '/groups/' + roomFor(nameC.text.trim(), '') + '.json',
                        {
                          'name': nameC.text.trim(),
                          'admin': myPhone,
                          'adminName': myName,
                          'members': {myPhone: myName},
                        });
                  }
                }
                Navigator.pop(d);
              },
              child: Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void broadcast() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Broadcast: sab ko aik message'),
          content: TextField(
              controller: c, decoration: InputDecoration(hintText: 'Message likho')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
            TextButton(
              onPressed: () async {
                for (final chat in allChats) {
                  if (chat[1].isNotEmpty) {
                    await postMsg(roomFor(chat[0], chat[1]),
                        {'text': c.text, 'type': 'text'});
                  }
                }
                Navigator.pop(d);
              },
              child: Text('Bhejo'),
            ),
          ],
        );
      },
    );
  }

  void otpLogin() {
    final phoneC = TextEditingController(text: myPhone);
    final codeC = TextEditingController();
    String sentCode = '';
    showDialog(
      context: context,
      builder: (d) {
        return StatefulBuilder(builder: (d2, setD) {
          return AlertDialog(
            title: Text('OTP Login'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: 'Mobile number'),
                ),
                if (sentCode.isNotEmpty) ...[
                  SizedBox(height: 10),
                  Text('Demo code (SMS wali service baad me): ' + sentCode,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    controller: codeC,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Code likho'),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
              TextButton(
                onPressed: () async {
                  if (sentCode.isEmpty) {
                    sentCode =
                        (100000 + Random().nextInt(900000)).toString();
                    await httpSend('PUT', '/otp/' + phoneC.text.trim() + '.json',
                        {'code': sentCode});
                    setD(() {});
                  } else if (codeC.text.trim() == sentCode) {
                    myPhone = phoneC.text.trim();
                    saveAll();
                    setOnline();
                    Navigator.pop(d);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Login ho gaya ✅')),
                    );
                  }
                },
                child: Text(sentCode.isEmpty ? 'Code bhejo' : 'Login'),
              ),
            ],
          );
        });
      },
    );
  }

  void settings() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        return ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: Icon(Icons.apps),
              title: Text('Sab Features (50 wale)'),
              onTap: () {
                Navigator.pop(d);
                Navigator.push(context, MaterialPageRoute(builder: (_) => MegaPage()));
              },
            ),
            ListTile(
              leading: Icon(Icons.people),
              title: Text('Sab users dekho / dost search karo'),
              onTap: () {
                Navigator.pop(d);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => UsersPage()));
              },
            ),
            ListTile(
              leading: Icon(Icons.sms),
              title: Text('OTP login'),
              onTap: () {
                Navigator.pop(d);
                otpLogin();
              },
            ),
            ListTile(
              leading: Icon(Icons.language),
              title: Text(lang == 'ur' ? 'English karo' : 'Urdu karo'),
              onTap: () {
                setState(() => lang = lang == 'ur' ? 'en' : 'ur');
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.text_fields),
              title: Text('Font bara karo'),
              onTap: () {
                setState(() => fontSize = fontSize >= 22 ? 14 : fontSize + 2);
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.wallpaper),
              title: Text('Chat wallpaper change'),
              onTap: () {
                setState(() => wallpaper = (wallpaper + 1) % 4);
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.lock),
              title: Text('App PIN lagao / change'),
              onTap: () {
                Navigator.pop(d);
                final c = TextEditingController();
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Naya PIN (khali = band)'),
                      content: TextField(
                          controller: c, keyboardType: TextInputType.number),
                      actions: [
                        TextButton(
                          onPressed: () {
                            appPin = c.text.trim();
                            saveAll();
                            Navigator.pop(dd);
                          },
                          child: Text('Save'),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.campaign),
              title: Text('Broadcast message'),
              onTap: () {
                Navigator.pop(d);
                broadcast();
              },
            ),
            ListTile(
              leading: Icon(Icons.group_add),
              title: Text('Naya group'),
              onTap: () {
                Navigator.pop(d);
                addContact(true);
              },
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
          title: Text('Easy Chat PK', style: TextStyle(color: Colors.white)),
          actions: [
            IconButton(
              icon: Icon(Icons.people, color: Colors.white),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => UsersPage())),
            ),
            IconButton(
              icon: Icon(Icons.settings, color: Colors.white),
              onPressed: settings,
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                if (v == 'd') {
                  darkMode.value = !darkMode.value;
                  saveAll();
                } else {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ProfilePage()));
                  setOnline();
                  setState(() {});
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'p', child: Text('Profile')),
                PopupMenuItem(
                  value: 'd',
                  child: Text(darkMode.value ? 'Light Mode' : 'Dark Mode'),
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
        body: TabBarView(children: [ChatsTab(), StatusTab(), CallsTab()]),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Color(0xFF25D366),
          onPressed: () => addContact(false),
          child: Icon(Icons.person_add, color: Colors.white),
        ),
      ),
    );
  }
}

class UsersPage extends StatefulWidget {
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  List<List<String>> users = [];
  String search = '';

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    try {
      final body = await httpGet('/users.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <List<String>>[];
      data.forEach((phone, v) {
        if (phone != myPhone) {
          list.add([v['name'] ?? phone, phone, v['about'] ?? '']);
        }
      });
      if (mounted) setState(() => users = list);
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    final shown = users
        .where((u) =>
            u[0].toLowerCase().contains(search.toLowerCase()) ||
            u[1].contains(search))
        .toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text('Sab Users', style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(10),
            child: TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: InputDecoration(
                hintText: 'Naam ya number search karo...',
                prefixIcon: Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
              ),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text('Abhi koi user nahi mila'))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xFF25D366),
                          child: Text(shown[i][0][0].toUpperCase(),
                              style: TextStyle(color: Colors.white)),
                        ),
                        title: Text(shown[i][0]),
                        subtitle: Text(shown[i][1] + ' • ' + shown[i][2]),
                        trailing: Icon(Icons.chat, color: Color(0xFF075E54)),
                        onTap: () {
                          final exists =
                              allChats.any((c) => c[1] == shown[i][1]);
                          if (!exists) {
                            allChats.insert(0, [
                              shown[i][0],
                              shown[i][1],
                              'Chat shuru karo',
                              'Abhi'
                            ]);
                            saveAll();
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                  name: shown[i][0], phone: shown[i][1]),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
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
  final p = TextEditingController(text: myPhone);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text('Profile', style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                final photo = await pickPhotoBase64();
                if (photo.isNotEmpty) {
                  setState(() => myPhoto = photo);
                  saveAll();
                }
              },
              child: CircleAvatar(
                radius: 55,
                backgroundColor: Color(0xFF25D366),
                backgroundImage: myPhoto.isEmpty
                    ? null
                    : MemoryImage(base64Decode(myPhoto)),
                child: myPhoto.isEmpty
                    ? Icon(Icons.camera_alt, color: Colors.white, size: 40)
                    : null,
              ),
            ),
            Text('Photo lagane ke liye dabao'),
            SizedBox(height: 20),
            TextField(
              controller: n,
              decoration: InputDecoration(
                  labelText: 'Apna naam', border: OutlineInputBorder()),
            ),
            SizedBox(height: 15),
            TextField(
              controller: p,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                  labelText: 'Mobile number', border: OutlineInputBorder()),
            ),
            SizedBox(height: 15),
            TextField(
              controller: a,
              decoration: InputDecoration(
                  labelText: 'About', border: OutlineInputBorder()),
            ),
            SizedBox(height: 25),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Color(0xFF075E54)),
              onPressed: () {
                myName = n.text;
                myPhone = p.text.trim();
                myAbout = a.text;
                saveAll();
                Navigator.pop(context);
              },
              child: Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatsTab extends StatefulWidget {
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  String search = '';
  bool showArchived = false;

  void chatMenu(List<String> chat) {
    final id = chat[0] + chat[1];
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon),
            title: Text(title),
            onTap: () {
              fn();
              saveAll();
              Navigator.pop(d);
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.push_pin, pinned.contains(id) ? 'Unpin' : 'Pin karo',
                () {
              setState(() =>
                  pinned.contains(id) ? pinned.remove(id) : pinned.add(id));
            }),
            item(Icons.volume_off, muted.contains(id) ? 'Unmute' : 'Mute karo',
                () {
              setState(() =>
                  muted.contains(id) ? muted.remove(id) : muted.add(id));
            }),
            item(Icons.archive,
                archived.contains(id) ? 'Unarchive' : 'Archive karo', () {
              setState(() => archived.contains(id)
                  ? archived.remove(id)
                  : archived.add(id));
            }),
            item(Icons.block, blocked.contains(id) ? 'Unblock' : 'Block karo',
                () {
              setState(() =>
                  blocked.contains(id) ? blocked.remove(id) : blocked.add(id));
            }),
            item(Icons.delete, 'Chat delete', () {
              setState(() => allChats.remove(chat));
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var chats = allChats.where((c) {
      final id = c[0] + c[1];
      final inArchive = archived.contains(id);
      return (showArchived ? inArchive : !inArchive) &&
          (c[0].toLowerCase().contains(search.toLowerCase()) ||
              c[1].contains(search));
    }).toList();
    chats.sort((a, b) {
      final pa = pinned.contains(a[0] + a[1]) ? 0 : 1;
      final pb = pinned.contains(b[0] + b[1]) ? 0 : 1;
      return pa.compareTo(pb);
    });

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(10),
          child: TextField(
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              hintText: 'Search karo...',
              prefixIcon: Icon(Icons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
            ),
          ),
        ),
        ListTile(
          leading: Icon(Icons.archive),
          title: Text(showArchived ? 'Archived band karo' : 'Archived chats'),
          onTap: () => setState(() => showArchived = !showArchived),
        ),
        Expanded(
          child: chats.isEmpty
              ? Center(child: Text('Koi chat nahi hai'))
              : ListView.builder(
                  itemCount: chats.length,
                  itemBuilder: (context, i) {
                    final id = chats[i][0] + chats[i][1];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(0xFF25D366),
                        child: Text(chats[i][0][0].toUpperCase(),
                            style: TextStyle(color: Colors.white)),
                      ),
                      title: Text(
                        chats[i][0] + (pinned.contains(id) ? ' 📌' : ''),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text((muted.contains(id) ? '🔕 ' : '') +
                          (chats[i][1].isEmpty
                              ? chats[i][2]
                              : chats[i][1] + ' • ' + chats[i][2])),
                      trailing:
                          Text(chats[i][3], style: TextStyle(color: Colors.green)),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                                name: chats[i][0], phone: chats[i][1]),
                          ),
                        );
                        setState(() {});
                      },
                      onLongPress: () => chatMenu(chats[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class StatusTab extends StatefulWidget {
  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  List<List<String>> statuses = [];

  @override
  void initState() {
    super.initState();
    loadStatuses();
  }

  Future<void> loadStatuses() async {
    try {
      final body = await httpGet('/status.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <List<String>>[];
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((phone, v) {
        final t = v['time'] ?? 0;
        if (now - t > 24 * 60 * 60 * 1000) {
          httpSend('DELETE', '/status/' + phone + '.json', {});
          return;
        }
        if (phone != myPhone) {
          list.add([v['name'] ?? phone, v['text'] ?? '', phone, v['photo'] ?? '']);
        }
      });
      if (mounted) setState(() => statuses = list);
    } catch (e) {}
  }

  Future<void> postStatus(String text, String photo) async {
    myStatus = text;
    saveAll();
    await httpSend('PUT', '/status/' + myPhone + '.json', {
      'name': myName,
      'text': text,
      'photo': photo,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
    setState(() {});
  }

  void addStatus() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Status lagao'),
          content: TextField(
              controller: c,
              decoration: InputDecoration(hintText: 'Aaj ka din acha hai')),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(d);
                final photo = await pickPhotoBase64();
                if (photo.isNotEmpty) postStatus(c.text, photo);
              },
              child: Text('Photo status'),
            ),
            TextButton(
              onPressed: () {
                postStatus(c.text, '');
                Navigator.pop(d);
              },
              child: Text('Text status'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: loadStatuses,
      child: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Color(0xFF25D366),
              backgroundImage:
                  myPhoto.isEmpty ? null : MemoryImage(base64Decode(myPhoto)),
              child: myPhoto.isEmpty
                  ? Icon(Icons.add, color: Colors.white)
                  : null,
            ),
            title: Text(myName, style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(myStatus),
            onTap: addStatus,
          ),
          Divider(),
          for (final s in statuses)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.teal,
                child: Text(s[0][0].toUpperCase(),
                    style: TextStyle(color: Colors.white)),
              ),
              title: Text(s[0]),
              subtitle: Text(s[1]),
              onTap: () async {
                await httpSend('PUT',
                    '/status/' + s[2] + '/viewers/' + myPhone + '.json', myName);
                showDialog(
                  context: context,
                  builder: (d) {
                    return AlertDialog(
                      title: Text(s[0]),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s[3].isNotEmpty)
                            Image.memory(base64Decode(s[3])),
                          Text(s[1]),
                        ],
                      ),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d),
                            child: Text('Band karo')),
                      ],
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class CallsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: allChats.length,
      itemBuilder: (context, i) {
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text(allChats[i][0][0].toUpperCase(),
                style: TextStyle(color: Colors.white)),
          ),
          title: Text(allChats[i][0]),
          subtitle:
              Text(allChats[i][1].isEmpty ? 'Number nahi hai' : allChats[i][1]),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.videocam, color: Color(0xFF075E54)),
                onPressed: () {
                  launchUrl(Uri.parse('https://meet.google.com/new'),
                      mode: LaunchMode.externalApplication);
                },
              ),
              IconButton(
                icon: Icon(Icons.call, color: Color(0xFF075E54)),
                onPressed: () {
                  if (allChats[i][1].isNotEmpty) {
                    launchUrl(Uri.parse('tel:' + allChats[i][1]));
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class Msg {
  final String key;
  final String text;
  final String type;
  final String sender;
  final String senderPhone;
  final String reply;
  final String reaction;
  final int time;
  final bool seen;
  final bool disappear;
  final bool edited;
  Msg(this.key, this.text, this.type, this.sender, this.senderPhone,
      this.reply, this.reaction, this.time, this.seen, this.disappear,
      this.edited);
}

class ChatScreen extends StatefulWidget {
  final String name;
  final String phone;
  ChatScreen({required this.name, required this.phone});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<Msg> messages = [];
  final TextEditingController controller = TextEditingController();
  bool showEmoji = false;
  bool otherTyping = false;
  bool disappearMode = false;
  bool recording = false;
  String presenceText = 'online';
  String replyTo = '';
  String chatSearch = '';
  int lastCount = -1;
  Timer? timer;
  final recorder = AudioRecorder();
  final player = AudioPlayer();

  final List<String> emojis = [
    '😀', '😂', '😍', '😎', '😢', '😡',
    '👍', '👎', '❤️', '🔥', '🎉', '🙏',
    '😴', '🤔', '👏', '💯', '😅', '🥰',
  ];
  final List<Color> walls = [
    Color(0xFFECE5DD),
    Color(0xFFD9FDD3),
    Color(0xFFDCEEFF),
    Color(0xFFFFE3EC),
  ];

  String room() => roomFor(widget.name, widget.phone);
  bool get isBlocked => blocked.contains(widget.name + widget.phone);
  bool get isGroup => widget.phone.isEmpty;

  @override
  void initState() {
    super.initState();
    loadAllChat();
    timer = Timer.periodic(Duration(seconds: 2), (_) => loadAllChat());
  }

  @override
  void dispose() {
    timer?.cancel();
    recorder.dispose();
    player.dispose();
    super.dispose();
  }

  Future<void> loadAllChat() async {
    await loadMessages();
    await loadTyping();
    await loadPresence();
  }

  Future<void> loadMessages() async {
    try {
      final body = await httpGet('/chats/' + room() + '.json');
      if (body == 'null' || body.isEmpty) return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <Msg>[];
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((key, v) {
        final m = Msg(
          key,
          v['text'] ?? '',
          v['type'] ?? 'text',
          v['sender'] ?? '',
          v['senderPhone'] ?? '',
          v['reply'] ?? '',
          v['reaction'] ?? '',
          v['time'] ?? 0,
          v['seen'] ?? false,
          v['disappear'] ?? false,
          v['edited'] ?? false,
        );
        if (m.disappear && now - m.time > 60000) {
          httpSend('DELETE', '/chats/' + room() + '/' + key + '.json', {});
          return;
        }
        list.add(m);
        if (m.senderPhone != myPhone && !m.seen) {
          httpSend(
              'PUT', '/chats/' + room() + '/' + key + '/seen.json', true);
        }
      });
      list.sort((a, b) => a.time.compareTo(b.time));
      lastCount = list.length;
      if (list.isNotEmpty) {
        for (final chat in allChats) {
          if (chat[0] == widget.name && chat[1] == widget.phone) {
            chat[2] =
                list.last.type == 'text' ? list.last.text : '[' + list.last.type + ']';
            chat[3] = TimeOfDay.fromDateTime(
                    DateTime.fromMillisecondsSinceEpoch(list.last.time))
                .format(context);
          }
        }
        saveAll();
      }
      if (mounted) setState(() => messages = list);
    } catch (e) {}
  }

  Future<void> loadTyping() async {
    try {
      final body = await httpGet('/typing/' + room() + '.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      bool typing = false;
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((key, v) {
        if (key != myPhone && now - (v['time'] ?? 0) < 4000) typing = true;
      });
      if (mounted) setState(() => otherTyping = typing);
    } catch (e) {}
  }

  Future<void> loadPresence() async {
    if (widget.phone.isEmpty) {
      if (mounted) setState(() => presenceText = 'group');
      return;
    }
    try {
      final body = await httpGet('/presence/' + widget.phone + '.json');
      if (body == 'null') {
        if (mounted) setState(() => presenceText = 'last seen recently');
        return;
      }
      final data = jsonDecode(body);
      final last = data['time'] ?? 0;
      final diff = DateTime.now().millisecondsSinceEpoch - last;
      final text = diff < 20000
          ? 'online'
          : 'last seen ' +
              TimeOfDay.fromDateTime(
                      DateTime.fromMillisecondsSinceEpoch(last))
                  .format(context);
      if (mounted) setState(() => presenceText = text);
    } catch (e) {}
  }

  void sendTyping() {
    httpSend('PUT', '/typing/' + room() + '/' + myPhone + '.json', {
      'name': myName,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> sendData(Map<String, dynamic> data) async {
    if (isBlocked) return;
    data['reply'] = replyTo;
    data['disappear'] = disappearMode;
    replyTo = '';
    await postMsg(room(), data);
    loadMessages();
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    controller.clear();
    setState(() => showEmoji = false);
    await sendData({'text': text, 'type': 'text'});
  }

  Future<void> toggleVoice() async {
    try {
      if (!recording) {
        if (await recorder.hasPermission()) {
          final dir = await getTemporaryDirectory();
          final path = dir.path +
              '/voice_' +
              DateTime.now().millisecondsSinceEpoch.toString() +
              '.m4a';
          await recorder.start(RecordConfig(), path: path);
          setState(() => recording = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('🎤 Recording... band karne ke liye mic phir dabao')),
          );
        }
      } else {
        final path = await recorder.stop();
        setState(() => recording = false);
        if (path != null) {
          final bytes = await File(path).readAsBytes();
          if (bytes.length > 700000) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voice bohat lambi hai, choti bhejo')),
            );
            return;
          }
          await sendData({'text': base64Encode(bytes), 'type': 'voice'});
        }
      }
    } catch (e) {
      setState(() => recording = false);
    }
  }

  Future<void> playVoice(Msg m) async {
    try {
      await player.stop();
      await player.play(BytesSource(base64Decode(m.text)));
    } catch (e) {}
  }

  void callLink(bool video, bool share) async {
    final code = room().replaceAll('_', '') +
        DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    final link = 'https://meet.jit.si/easychatpk' + code;
    final label = share
        ? '🖥️ Screen share call: '
        : (video ? '📹 Video call: ' : '📞 Voice call: ');
    await sendData({'text': label + link, 'type': 'text'});
    launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }

  void attachMenu() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon, color: Color(0xFF075E54)),
            title: Text(title),
            onTap: () {
              Navigator.pop(d);
              fn();
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.photo, 'Photo bhejo', () async {
              final photo = await pickPhotoBase64();
              if (photo.isNotEmpty) sendData({'text': photo, 'type': 'image'});
            }),
            item(Icons.mic, recording ? 'Voice band karke bhejo' : 'Voice recording karo',
                toggleVoice),
            item(Icons.emoji_emotions, 'Sticker bhejo 😂', () {
              sendData({'text': '😂', 'type': 'sticker'});
            }),
            item(Icons.gif, 'GIF bhejo', () {
              sendData({
                'text':
                    'https://media.giphy.com/media/3o7abKhOpu0NwenH3O/giphy.gif',
                'type': 'gif',
              });
            }),
            item(Icons.location_on, 'Location bhejo', () {
              sendData({
                'text': '📍 Meri location: https://maps.google.com/?q=Faisalabad',
                'type': 'text',
              });
            }),
            item(Icons.contact_phone, 'Apna contact bhejo', () {
              sendData(
                  {'text': '👤 ' + myName + '\n📞 ' + myPhone, 'type': 'text'});
            }),
            item(Icons.description, 'Document bhejo', () {
              sendData({'text': '📄 Document.pdf', 'type': 'text'});
            }),
            item(Icons.screen_share, 'Screen share call', () {
              callLink(true, true);
            }),
          ],
        );
      },
    );
  }

  void msgMenu(Msg m) {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon),
            title: Text(title),
            onTap: () {
              Navigator.pop(d);
              fn();
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.reply, 'Reply karo', () {
              setState(() =>
                  replyTo = m.type == 'text' ? m.text : '[' + m.type + ']');
            }),
            item(Icons.favorite, 'Reaction ❤️', () async {
              await httpSend('PUT',
                  '/chats/' + room() + '/' + m.key + '/reaction.json', '❤️');
              loadMessages();
            }),
            item(Icons.star, starred.contains(m.key) ? 'Unstar' : 'Star karo',
                () {
              setState(() => starred.contains(m.key)
                  ? starred.remove(m.key)
                  : starred.add(m.key));
              saveAll();
            }),
            item(Icons.forward, 'Forward karo', () {
              showDialog(
                context: context,
                builder: (dd) {
                  return AlertDialog(
                    title: Text('Kis ko bhejen?'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final chat in allChats)
                          ListTile(
                            title: Text(chat[0]),
                            onTap: () async {
                              Navigator.pop(dd);
                              await postMsg(roomFor(chat[0], chat[1]),
                                  {'text': m.text, 'type': m.type});
                            },
                          ),
                      ],
                    ),
                  );
                },
              );
            }),
            if (m.senderPhone == myPhone && m.type == 'text')
              item(Icons.edit, 'Message edit karo', () {
                final c = TextEditingController(text: m.text);
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Edit karo'),
                      content: TextField(controller: c),
                      actions: [
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(dd);
                            await httpSend(
                                'PUT',
                                '/chats/' + room() + '/' + m.key + '/text.json',
                                c.text);
                            await httpSend(
                                'PUT',
                                '/chats/' +
                                    room() +
                                    '/' +
                                    m.key +
                                    '/edited.json',
                                true);
                            loadMessages();
                          },
                          child: Text('Save'),
                        ),
                      ],
                    );
                  },
                );
              }),
            if (m.senderPhone == myPhone)
              item(Icons.delete, 'Delete for everyone', () async {
                await httpSend(
                    'DELETE', '/chats/' + room() + '/' + m.key + '.json', {});
                loadMessages();
              }),
          ],
        );
      },
    );
  }

  Future<void> groupMembers() async {
    String admin = '';
    Map<String, dynamic> members = {};
    try {
      final body = await httpGet('/groups/' + room() + '.json');
      if (body != 'null') {
        final data = jsonDecode(body);
        admin = data['adminName'] ?? '';
        members = Map<String, dynamic>.from(data['members'] ?? {});
      }
    } catch (e) {}
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Group Members'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('👑 Admin: ' + (admin.isEmpty ? myName : admin)),
              SizedBox(height: 10),
              if (members.isEmpty) Text(myName + ' (tum)'),
              for (final e in members.entries)
                Row(
                  children: [
                    Expanded(child: Text(e.value.toString() + ' • ' + e.key)),
                    if (e.key != myPhone)
                      IconButton(
                        icon: Icon(Icons.person_remove, size: 20),
                        onPressed: () async {
                          await httpSend(
                              'DELETE',
                              '/groups/' +
                                  room() +
                                  '/members/' +
                                  e.key +
                                  '.json',
                              {});
                          Navigator.pop(d);
                        },
                      ),
                  ],
                ),
              Divider(),
              Text('Add karne ke liye dabao:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              for (final chat in allChats.where((c) => c[1].isNotEmpty))
                ListTile(
                  dense: true,
                  title: Text(chat[0]),
                  subtitle: Text(chat[1]),
                  trailing: Icon(Icons.person_add),
                  onTap: () async {
                    await httpSend(
                        'PUT',
                        '/groups/' + room() + '/members/' + chat[1] + '.json',
                        chat[0]);
                    Navigator.pop(d);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Band karo')),
          ],
        );
      },
    );
  }

  void chatOptions() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        return ListView(
          shrinkWrap: true,
          children: [
            if (isGroup)
              ListTile(
                leading: Icon(Icons.group),
                title: Text('Group members / admin'),
                onTap: () {
                  Navigator.pop(d);
                  groupMembers();
                },
              ),
            ListTile(
              leading: Icon(Icons.search),
              title: Text('Chat me search karo'),
              onTap: () {
                Navigator.pop(d);
                final c = TextEditingController();
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Message dhundo'),
                      content: TextField(controller: c),
                      actions: [
                        TextButton(
                          onPressed: () {
                            setState(() => chatSearch = c.text.trim());
                            Navigator.pop(dd);
                          },
                          child: Text('Search'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => chatSearch = '');
                            Navigator.pop(dd);
                          },
                          child: Text('Sab dikhao'),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.timer),
              title: Text(disappearMode
                  ? 'Disappearing band karo'
                  : 'Disappearing message on (1 minute)'),
              onTap: () {
                setState(() => disappearMode = !disappearMode);
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.backup),
              title: Text('Chat backup dekho'),
              onTap: () {
                Navigator.pop(d);
                final text = messages
                    .map((m) =>
                        m.sender +
                        ': ' +
                        (m.type == 'text' ? m.text : '[' + m.type + ']'))
                    .join('\n');
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Chat Backup'),
                      content: SingleChildScrollView(child: SelectableText(text)),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dd),
                            child: Text('Band karo')),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.block),
              title: Text(isBlocked ? 'Unblock karo' : 'Block karo'),
              onTap: () {
                setState(() {
                  final id = widget.name + widget.phone;
                  blocked.contains(id) ? blocked.remove(id) : blocked.add(id);
                });
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.report),
              title: Text('Report karo'),
              onTap: () async {
                Navigator.pop(d);
                await httpSend('POST', '/reports.json', {
                  'by': myPhone,
                  'against': widget.phone,
                  'time': DateTime.now().millisecondsSinceEpoch,
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Report bhej di gayi')),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget msgContent(Msg m) {
    if (m.type == 'image') {
      try {
        return Image.memory(base64Decode(m.text), width: 220);
      } catch (e) {
        return Text('Photo');
      }
    }
    if (m.type == 'gif') return Image.network(m.text, width: 220);
    if (m.type == 'sticker')
      return Text(m.text, style: TextStyle(fontSize: 70));
    if (m.type == 'voice') {
      return InkWell(
        onTap: () => playVoice(m),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill, color: Color(0xFF075E54), size: 36),
            Text(' 🎤 Voice message'),
          ],
        ),
      );
    }
    return Text(m.text, style: TextStyle(fontSize: fontSize));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shown = chatSearch.isEmpty
        ? messages
        : messages
            .where((m) =>
                m.type == 'text' &&
                m.text.toLowerCase().contains(chatSearch.toLowerCase()))
            .toList();
    return Scaffold(
      backgroundColor: isDark ? null : walls[wallpaper],
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.name, style: TextStyle(color: Colors.white)),
            Text(
              otherTyping ? 'typing...' : presenceText,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.videocam, color: Colors.white),
            onPressed: () => callLink(true, false),
          ),
          IconButton(
            icon: Icon(Icons.call, color: Colors.white),
            onPressed: () => callLink(false, false),
          ),
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.white),
            onPressed: chatOptions,
          ),
        ],
      ),
      body: Column(
        children: [
          if (chatSearch.isNotEmpty)
            Container(
              padding: EdgeInsets.all(8),
              color: Colors.amber[100],
              child: Row(
                children: [
                  Expanded(child: Text('Search: ' + chatSearch)),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => setState(() => chatSearch = ''),
                  ),
                ],
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text('Pehla message bhejo'))
                : ListView.builder(
                    padding: EdgeInsets.all(12),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final m = shown[i];
                      final isMe = m.senderPhone == myPhone;
                      final timeText = TimeOfDay.fromDateTime(
                              DateTime.fromMillisecondsSinceEpoch(m.time))
                          .format(context);
                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => msgMenu(m),
                          child: Container(
                            margin: EdgeInsets.symmetric(vertical: 4),
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? (isDark
                                      ? Color(0xFF005C4B)
                                      : Color(0xFFDCF8C6))
                                  : (isDark
                                      ? Color(0xFF202C33)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isMe)
                                  Text(
                                    m.sender,
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (m.reply.isNotEmpty)
                                  Container(
                                    padding: EdgeInsets.all(6),
                                    color: Colors.black12,
                                    child: Text('↩️ ' + m.reply,
                                        style: TextStyle(fontSize: 12)),
                                  ),
                                msgContent(m),
                                Text(
                                  (starred.contains(m.key) ? '⭐ ' : '') +
                                      (m.reaction.isEmpty
                                          ? ''
                                          : m.reaction + ' ') +
                                      (m.edited ? 'edited ' : '') +
                                      (isMe ? timeText + ' ✓✓' : timeText),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe && m.seen
                                        ? Colors.lightBlue
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (replyTo.isNotEmpty)
            Container(
              padding: EdgeInsets.all(8),
              color: Colors.black12,
              child: Row(
                children: [
                  Expanded(child: Text('Reply: ' + replyTo)),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => setState(() => replyTo = ''),
                  ),
                ],
              ),
            ),
          if (isBlocked)
            Padding(
              padding: EdgeInsets.all(12),
              child: Text('Tum ne is ko block kiya hai 🚫'),
            )
          else
            Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => showEmoji = !showEmoji),
                    icon: Icon(Icons.emoji_emotions,
                        color: Color(0xFF25D366), size: 30),
                  ),
                  IconButton(
                    onPressed: attachMenu,
                    icon: Icon(Icons.attach_file, color: Color(0xFF25D366)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onChanged: (_) => sendTyping(),
                      decoration: InputDecoration(
                        hintText: recording
                            ? 'Recording ho rahi hai...'
                            : 'Message likho...',
                        filled: true,
                        fillColor: isDark ? Color(0xFF202C33) : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: toggleVoice,
                    icon: Icon(recording ? Icons.stop_circle : Icons.mic,
                        color: recording ? Colors.red : Color(0xFF25D366)),
                  ),
                  IconButton(
                    onPressed: send,
                    icon: Icon(Icons.send, color: Color(0xFF25D366)),
                  ),
                ],
              ),
            ),
          if (showEmoji)
            Container(
              height: 180,
              color: isDark ? Color(0xFF202C33) : Colors.grey[200],
              child: GridView.count(
                crossAxisCount: 6,
                children: emojis.map((e) {
                  return InkWell(
                    onTap: () {
                      setState(() => controller.text = controller.text + e);
                      sendTyping();
                    },
                    child: Center(
                        child: Text(e, style: TextStyle(fontSize: 30))),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
