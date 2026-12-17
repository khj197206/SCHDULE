import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:schedule_hj/store.dart';
import 'package:schedule_hj/main.dart';

void main(){
  late Directory dir;
  setUp((){dir=Directory.systemTemp.createTempSync();});
  tearDown(()=>dir.deleteSync(recursive:true));
  test('알림 시간이 전날로 넘어가는 경우',(){
    final e=Entry(1,'회의','',DateTime(2027,1,1,0,10),30,null);
    expect(e.alarm,DateTime(2026,12,31,23,40));
    expect(clock(e.time),'00:10');
  });
  test('저장, 정렬, 재시작, 수정, 사진 제거, 삭제',()async{
    final a=Agenda(dir);
    final photo=a.file('capture.jpg')..writeAsBytesSync([1,2]);
    final x=Entry(1,'수업','메모',DateTime(2027,3,2),-1,'1.jpg');
    final y=Entry(2,'회의','',DateTime(2027,3,1),-1,null);
    await a.commit(null,x,photo);
    await a.commit(null,y,null);
    final b=Agenda(dir);
    await b.load();
    expect(b.entries.first.title,'회의');
    expect(b.file('1.jpg').existsSync(),isTrue);
    await b.commit(x,Entry(1,'수정','',x.time,-1,null),null);
    expect(b.file('1.jpg').existsSync(),isFalse);
    await b.commit(y,null,null);
    await a.load();
    expect(a.entries.single.title,'수정');
  });
  testWidgets('홈에서 새 일정 열기',(tester)async{
    await tester.pumpWidget(Schedule(Agenda(dir)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();
    expect(find.text('새 일정'),findsOneWidget);
  });
}
