import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class Entry {
  final int id, lead;
  final String title, note;
  final String? photo;
  final DateTime time;
  const Entry(this.id, this.title, this.note, this.time, this.lead, this.photo);
  DateTime get alarm => time.subtract(Duration(minutes: lead));
  Map<String, dynamic> toJson() => {'id':id,'title':title,'note':note,
    'time':time.millisecondsSinceEpoch,'lead':lead,'photo':photo};
  factory Entry.read(Map<String,dynamic> m) => Entry(m['id'],m['title'],m['note'],
    DateTime.fromMillisecondsSinceEpoch(m['time']),m['lead'],m['photo']);
}

class Agenda extends ChangeNotifier {
  final Directory dir;
  Agenda(this.dir);
  final plugin = FlutterLocalNotificationsPlugin();
  List<Entry> entries = [];
  bool ready = false;
  File file(String name) => File('${dir.path}/$name');

  Future<void> load() async {
    final db = file('agenda.json');
    if(await db.exists()){
      final rows = jsonDecode(await db.readAsString()) as List;
      entries = rows.map((e)=>Entry.read(e)).toList();
    }
    notifyListeners();
  }

  Future<void> initAlerts() async {
    ready = await plugin.initialize(settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notice'))) ?? false;
  }

  Future<bool> allow() async {
    if(!ready) await initAlerts();
      return await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission() ?? false;
  }

  Future<String?> commit(Entry? old, Entry? next, File? capture) async {
    final list = entries.where((e)=>e.id!=old?.id).toList();
    if(next!=null) list.add(next);
    list.sort((a,b)=>a.time.compareTo(b.time));
    if(capture!=null && next!=null) await capture.copy(file(next.photo!).path);
    final tmp = file('agenda.tmp');
    await tmp.writeAsString(jsonEncode(list),flush:true);
    await tmp.rename(file('agenda.json').path);
    entries = list;
    notifyListeners();
    if(old?.photo!=null && old!.photo!=next?.photo){
      try {await file(old.photo!).delete();} on FileSystemException { /* 이미 삭제됨 */ }
    }
    if((old?.lead??-1)<0 && (next?.lead??-1)<0) return null;
    try {
      if(!ready) await initAlerts();
      if(old!=null && old.lead>=0) await plugin.cancel(id:old.id);
      if(next!=null && next.lead>=0){
        if(!await allow()) return '일정은 저장했지만 알림 권한이 없습니다. 설정에서 허용한 뒤 다시 저장하세요.';
        await plugin.zonedSchedule(id:next.id,title:next.title,
          body:'${clock(next.time)} 시작',scheduledDate:tz.TZDateTime.from(next.alarm,tz.UTC),
          notificationDetails:const NotificationDetails(
            android:AndroidNotificationDetails('agenda','일정 알림',
              importance:Importance.high,priority:Priority.high)),
          androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle);
      }
    } catch (_) {return '일정 변경은 저장했지만 알림을 갱신하지 못했습니다.';}
    return null;
  }
}
String clock(DateTime t)=>'${t.hour.toString().padLeft(2,"0")}:${t.minute.toString().padLeft(2,"0")}';
