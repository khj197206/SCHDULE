import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'store.dart';

const ink = Color(0xff16294a);
const blue = Color(0xff3856de);
const days = '월화수목금토일';
String label(DateTime d)=>'${d.month}월 ${d.day}일 (${days[d.weekday-1]})';
const alerts = {-1:'알림 없음',0:'시작 시간',10:'10분 전',30:'30분 전',60:'1시간 전',1440:'하루 전'};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  try {
    final data = Agenda(await getApplicationDocumentsDirectory());
    await data.load();
    try {await data.initAlerts();} catch (_) { /* 설정 시 재시도 */ }
    runApp(Schedule(data));
  } catch (_) {
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Text('저장된 일정을 열 수 없습니다.\n저장 공간을 확인하고 다시 실행해 주세요.')))));
  }
}
class Schedule extends StatelessWidget {
  final Agenda data;
  const Schedule(this.data,{super.key});
  @override
  Widget build(BuildContext context)=>MaterialApp(
    title:'스케줄관리',debugShowCheckedModeBanner:false,
    locale:const Locale('ko','KR'),supportedLocales:const [Locale('ko','KR')],
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:blue).copyWith(primary:blue),
      scaffoldBackgroundColor:const Color(0xfff4f6fc),
      appBarTheme:const AppBarTheme(backgroundColor:Color(0xfff4f6fc),foregroundColor:ink),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
    home:Home(data));
}
Future<DateTime?> calendar(BuildContext c,DateTime day)=>showDatePicker(
  context:c,initialDate:day,firstDate:DateTime(2000),lastDate:DateTime(2100,12,31));
class Home extends StatefulWidget {
  final Agenda data;
  const Home(this.data,{super.key});
  @override
  State<Home> createState()=>_HomeState();
}
class _HomeState extends State<Home> {
  DateTime day=DateTime.now();
  String query='';
  bool searching=false;
  Future<void> edit([Entry? e]) async {
    final result=await Navigator.push<(DateTime,String?)>(context,
      MaterialPageRoute(builder:(_)=>Editor(widget.data,day,e)));
    if(!mounted || result==null)return;
    setState((){day=result.$1; searching=false;query='';});
    if(result.$2!=null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(result.$2!)));
  }
  @override
  Widget build(BuildContext context){
    final monday=DateUtils.addDaysToDate(day,1-day.weekday);
    return Scaffold(
      appBar:AppBar(title:const Text('스케줄관리',style:TextStyle(fontWeight:FontWeight.bold)),actions:[
        TextButton(onPressed:()=>setState((){day=DateTime.now();searching=false;query='';}),child:const Text('오늘')),
        IconButton(tooltip:'전체 일정 검색',onPressed:()=>setState((){searching=!searching;query='';}),
          icon:Icon(searching?Icons.close:Icons.search))]),
      floatingActionButton:FloatingActionButton.extended(backgroundColor:blue,foregroundColor:Colors.white,
        onPressed:()=>edit(),icon:const Icon(Icons.add),label:const Text('일정 추가')),
      body:SafeArea(child:ListenableBuilder(listenable:widget.data,builder:(context,_){
        final all=widget.data.entries;
        final visible=all.where((e)=>searching?'${e.title} ${e.note}'.toLowerCase().contains(query):
          DateUtils.isSameDay(day,e.time)).toList();
        return ListView(padding:const EdgeInsets.fromLTRB(16,12,16,108),children:[
          if(searching) TextField(autofocus:true,decoration:const InputDecoration(hintText:'전체 일정에서 제목 또는 메모 검색'),
            onChanged:(s)=>setState(()=>query=s.trim().toLowerCase()))
          else Container(padding:const EdgeInsets.symmetric(vertical:14,horizontal:8),
            decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(26)),
            child:Column(children:[
              Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                for(final n in [-1,0,1])
                  if(n==0) TextButton(onPressed:()async{
                    final d=await calendar(context,day);
                    if(mounted && d!=null)setState(()=>day=d);
                  },child:Text('${day.year}년 ${day.month}월  ▾',style:const TextStyle(color:Colors.white,fontSize:19)))
                  else IconButton(color:Colors.white,tooltip:n<0?'이전 주':'다음 주',onPressed:(){
                    final d=DateUtils.addDaysToDate(day,7*n);
                    if(d.year>=2000 && d.year<=2100)setState(()=>day=d);
                  },icon:Icon(n<0?Icons.chevron_left:Icons.chevron_right))]),
              Row(children:List.generate(7,(i){
                final d=DateUtils.addDaysToDate(monday,i);
                final selected=DateUtils.isSameDay(day,d);
                final color=selected?ink:Colors.white;
                return Expanded(child:InkWell(onTap:(){
                  if(d.year>=2000 && d.year<=2100)setState(()=>day=d);
                },child:Container(padding:const EdgeInsets.symmetric(vertical:10),
                  decoration:BoxDecoration(color:selected?const Color(0xff85efdb):null,borderRadius:BorderRadius.circular(18)),
                  child:Column(children:[Text(days[i],style:TextStyle(color:color)),
                    const SizedBox(height:7),Text('${d.day}',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:color)),
                    const SizedBox(height:6),CircleAvatar(radius:2.5,backgroundColor:
                      all.any((e)=>DateUtils.isSameDay(e.time,d))?color:Colors.transparent)]))));
              }))])),
          Padding(padding:const EdgeInsets.symmetric(vertical:22,horizontal:4),
            child:Text('${searching?"검색 결과":label(day)}   ${visible.length}건',
              style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold,color:ink))),
          if(visible.isEmpty) Padding(padding:const EdgeInsets.only(top:48),child:Column(children:[
            const Icon(Icons.event_available_outlined,size:48,color:blue),const SizedBox(height:14),
            Text(searching?'검색 결과가 없습니다.':'등록된 일정이 없습니다.',style:const TextStyle(fontSize:16))])),
          for(final e in visible) Card(color:Colors.white,elevation:0,margin:const EdgeInsets.only(bottom:10),
            child:ListTile(contentPadding:const EdgeInsets.all(14),onTap:()=>edit(e),
              leading:Text(clock(e.time),style:const TextStyle(color:blue,fontWeight:FontWeight.bold,fontSize:17)),
              title:Text(e.title,style:const TextStyle(fontWeight:FontWeight.bold)),
              subtitle:Text([if(searching)label(e.time),if(e.note.isNotEmpty)e.note,
                if(e.lead>=0)'${alerts[e.lead]} 알림'].join(' · '),maxLines:2,overflow:TextOverflow.ellipsis),
              trailing:Icon(e.photo==null?Icons.chevron_right:Icons.photo_outlined)))]);
      })));
  }
}

class Editor extends StatefulWidget {
  final Agenda data;
  final DateTime day;
  final Entry? old;
  const Editor(this.data,this.day,this.old,{super.key});
  @override
  State<Editor> createState()=>_EditorState();
}
class _EditorState extends State<Editor>{
  late final title=TextEditingController(text:widget.old?.title);
  late final note=TextEditingController(text:widget.old?.note);
  late DateTime time=widget.old?.time??DateTime(widget.day.year,widget.day.month,widget.day.day,
    DateUtils.isSameDay(widget.day,DateTime.now())?DateTime.now().hour+1:9);
  late int lead=widget.old?.lead??-1;
  late String? photo=widget.old?.photo;
  File? capture;
  bool busy=false;
  String error='';
  @override
  void dispose(){title.dispose();note.dispose();super.dispose();}
  Future<void> save({bool remove=false}) async {
    if(busy)return;
    final old=widget.old;
    Entry? next;
    if(remove){
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:const Text('일정을 삭제할까요?'),content:const Text('첨부 사진과 예약 알림도 삭제됩니다.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),
        TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('삭제'))]));
      if(!mounted||ok!=true)return;
    }else{
      if(title.text.trim().isEmpty){setState(()=>error='제목을 입력하세요.');return;}
      var id=DateTime.now().microsecondsSinceEpoch%2147483647;
      while(widget.data.entries.any((e)=>e.id==id)){id=(id+1)%2147483647;}
      next=Entry(old?.id??id,title.text.trim(),note.text.trim(),time,lead,photo);
      if(lead>=0 && !next.alarm.isAfter(DateTime.now())){
        setState(()=>error='알림 시각이 지났습니다. 시간을 변경하거나 알림 없음을 선택하세요.');return;
      }
    }
    setState(()=>busy=true);
    try{
      final msg=await widget.data.commit(old,next,capture);
      if(mounted)Navigator.pop(context,(time,msg));
    }catch(_){
      if(mounted)setState((){busy=false;error='저장하지 못했습니다. 저장 공간을 확인하세요.';});
    }
  }
  Future<void> camera()async{
    try{
      final image=await ImagePicker().pickImage(source:ImageSource.camera,maxWidth:1920,imageQuality:85);
      if(mounted && image!=null)setState((){
        capture=File(image.path);photo='photo_${DateTime.now().microsecondsSinceEpoch}.jpg';
      });
    }catch(_){if(mounted)setState(()=>error='카메라를 열 수 없습니다. 카메라 앱을 확인하세요.');}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.old==null?'새 일정':'일정 수정'),actions:[
      if(widget.old!=null)IconButton(tooltip:'삭제',onPressed:busy?null:()=>save(remove:true),icon:const Icon(Icons.delete_outline))]),
    body:SafeArea(child:AbsorbPointer(absorbing:busy,child:ListView(padding:const EdgeInsets.all(20),children:[
      TextField(controller:title,maxLength:100,decoration:const InputDecoration(labelText:'일정 제목')),
      ListTile(leading:const Icon(Icons.calendar_today),title:Text('${time.year}년 ${label(time)}'),onTap:()async{
        final d=await calendar(context,time);
        if(mounted && d!=null)setState(()=>time=DateTime(d.year,d.month,d.day,time.hour,time.minute));
      }),
      ListTile(leading:const Icon(Icons.schedule),title:Text(clock(time)),onTap:()async{
        final t=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(time));
        if(mounted && t!=null)setState(()=>time=DateTime(time.year,time.month,time.day,t.hour,t.minute));
      }),
      DropdownButtonFormField<int>(initialValue:lead,decoration:const InputDecoration(prefixIcon:Icon(Icons.notifications_none)),
        items:[for(final a in alerts.entries)DropdownMenuItem(value:a.key,child:Text(a.value))],
        onChanged:(v)=>setState(()=>lead=v!)),
      const SizedBox(height:16),
      TextField(controller:note,minLines:3,maxLines:8,decoration:const InputDecoration(labelText:'메모',alignLabelWithHint:true)),
      if(photo!=null)...[
        const SizedBox(height:16),
        Image.file(capture??widget.data.file(photo!),height:230,errorBuilder:(_,e,s)=>const Text('사진을 열 수 없습니다.')),
        TextButton(onPressed:()=>setState((){photo=null;capture=null;}),child:const Text('사진 제거'))],
      OutlinedButton.icon(onPressed:camera,icon:const Icon(Icons.photo_camera_outlined),
        label:Text(photo==null?'사진 촬영':'다시 촬영')),
      if(error.isNotEmpty)Text(error,style:const TextStyle(color:Colors.red)),
      const SizedBox(height:16),
      FilledButton(onPressed:()=>save(),child:Padding(padding:const EdgeInsets.all(14),child:Text(busy?'저장 중…':'저장하기'))),
    ]))));
}
