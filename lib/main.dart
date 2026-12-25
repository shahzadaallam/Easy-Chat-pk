import 'package:flutter/material.dart';
void main()=>runApp(EasyChatPK());
class EasyChatPK extends StatelessWidget{
@override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'Easy Chat PK',home:HomeScreen());
}
class HomeScreen extends StatelessWidget{
@override Widget build(BuildContext context)=>DefaultTabController(length:3,child:Scaffold(
appBar:AppBar(title:Text('Easy Chat PK'),backgroundColor:Color(0xFF075E54),foregroundColor:Colors.white,
bottom:TabBar(labelColor:Colors.white,indicatorColor:Colors.white,tabs:[Tab(text:'CHATS'),Tab(text:'STATUS'),Tab(text:'CALLS')])),
body:TabBarView(children:[ChatList(),StatusScreen(),CallScreen()]),
floatingActionButton:FloatingActionButton(backgroundColor:Color(0xFF25D366),child:Icon(Icons.chat,color:Colors.white),onPressed:(){}),
));
}
class ChatList extends StatelessWidget{
final chats=[["Ahmed Bro","Assalam o Alaikum","10:30 AM"],["Ali","Call kar lo","9:15 AM"],["Family Group","Khana kha liya?","Kal"]];
@override Widget build(BuildContext context)=>ListView.builder(itemCount:chats.length,itemBuilder:(c,i)=>ListTile(
leading:CircleAvatar(radius:26,backgroundColor:Color(0xFF25D366),child:Icon(Icons.person,color:Colors.white)),
title:Text(chats[i][0],style:TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(chats[i][1]),
trailing:Text(chats[i][2],style:TextStyle(color:Colors.green,fontSize:12)),
onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>ChatScreen(name:chats[i][0]))),
));
}
class ChatScreen extends StatefulWidget{final String name;ChatScreen({required this.name});@override _ChatScreenState createState()=>_ChatScreenState();}
class _ChatScreenState extends State<ChatScreen>{
List messages=[["Assalam o Alaikum",false],["Walaikum Assalam bro",true]];
final controller=TextEditingController();
void send(){if(controller.text.trim().isEmpty)return;setState(()=>messages.add([controller.text,true]));controller.clear();}
@override Widget build(BuildContext context)=>Scaffold(backgroundColor:Color(0xFFECE5DD),
appBar:AppBar(title:Text(widget.name),backgroundColor:Color(0xFF075E54),foregroundColor:Colors.white,actions:[IconButton(icon:Icon(Icons.videocam),onPressed:(){}),IconButton(icon:Icon(Icons.call),onPressed:(){})]),
body:Column(children:[
Expanded(child:ListView.builder(padding:EdgeInsets.all(10),itemCount:messages.length,itemBuilder:(c,i){
bool me=messages[i][1];
return Align(alignment:me?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:EdgeInsets.symmetric(vertical:4),padding:EdgeInsets.all(12),
decoration:BoxDecoration(color:me?Color(0xFFDCF8C6):Colors.white,borderRadius:BorderRadius.circular(10)),child:Text(messages[i][0])));}) ),
Padding(padding:EdgeInsets.all(8),child:Row(children:[
Expanded(child:TextField(controller:controller,decoration:InputDecoration(hintText:'Message likho...',filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(25),borderSide:BorderSide.none)))),
SizedBox(width:6),
CircleAvatar(backgroundColor:Color(0xFF25D366),child:IconButton(icon:Icon(Icons.send,color:Colors.white),onPressed:send)),
])),
]));
}
class StatusScreen extends StatelessWidget{@override Widget build(BuildContext context)=>ListView(children:[
ListTile(leading:CircleAvatar(backgroundColor:Colors.green,child:Icon(Icons.add,color:Colors.white)),title:Text('My Status'),subtitle:Text('Tap to add status update')),
Divider(),
ListTile(leading:CircleAvatar(backgroundColor:Colors.teal,child:Icon(Icons.person,color:Colors.white)),title:Text('Ahmed Bro'),subtitle:Text('10 minutes ago')),
]);}
class CallScreen extends StatelessWidget{@override Widget build(BuildContext context)=>ListView(children:[
ListTile(leading:CircleAvatar(backgroundColor:Colors.green,child:Icon(Icons.person,color:Colors.white)),title:Text('Ahmed Bro'),subtitle:Text('Today, 10:00 AM'),trailing:Icon(Icons.call,color:Color(0xFF075E54))),
]);}
