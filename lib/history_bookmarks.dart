import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Store {
  static Future<void> addHistory(String url) async {
    if (url.isEmpty || url.startsWith('about:')) return;
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList('history') ?? [];
    list.remove(url);
    list.insert(0, url);
    if (list.length > 100) list.removeRange(100, list.length);
    await p.setStringList('history', list);
  }

  static Future<List<String>> getHistory() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList('history') ?? [];
  }

  static Future<void> clearHistory() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('history');
  }

  static Future<void> toggleBookmark(String url) async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList('bookmarks') ?? [];
    list.contains(url) ? list.remove(url) : list.insert(0, url);
    await p.setStringList('bookmarks', list);
  }

  static Future<List<String>> getBookmarks() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList('bookmarks') ?? [];
  }
}

class ListPage extends StatelessWidget {
  final String title;
  final Future<List<String>> future;
  final void Function(String) onTap;
  const ListPage({super.key, required this.title, required this.future, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder<List<String>>(
        future: future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          if (items.isEmpty) return const Center(child: Text('Abhi kuch save nahi hai'));
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => ListTile(
              leading: const Icon(Icons.language),
              title: Text(items[i], maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () {
                Navigator.pop(context);
                onTap(items[i]);
              },
            ),
          );
        },
      ),
    );
  }
}
