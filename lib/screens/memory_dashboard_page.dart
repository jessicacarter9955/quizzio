import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:wordweaver/models/memory_record.dart';
import 'package:wordweaver/models/memory_statistics.dart';
import 'package:wordweaver/models/language.dart';
import 'package:wordweaver/services/word_mistake_service.dart';
import 'package:wordweaver/services/topic_service.dart';

const _green=Color(0xFF30815D),_yellow=Color(0xFFFFD56C),_red=Color(0xFFC74755);
String _pairName(String p)=>p.split('_').map((code){
  for(final lang in Language.supported){if(lang.code==code)return lang.flag+' '+lang.name;}
  return code;
}).join(' → ');
String _topicName(String id){
  for(final t in TopicService().topics){if(t.id==id)return t.name;}
  return id;
}
String _percent(double? v)=>v==null?'—':(v*100).toStringAsFixed(0)+'%';

class MemoryDashboardPreview extends StatefulWidget {
  const MemoryDashboardPreview({super.key});
  @override
  State<MemoryDashboardPreview> createState()=>_MemoryDashboardPreviewState();
}
class _MemoryDashboardPreviewState extends State<MemoryDashboardPreview>{
  final _service=WordMistakeService();
  @override
  Widget build(BuildContext context)=>FutureBuilder<void>(future:_service.ready,builder:(context,snapshot){
    return ListenableBuilder(listenable:_service,builder:(context,_){
      final stats=MemoryStatistics(_service.memoryRecords);
      return Card(elevation:0,child:InkWell(onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const MemoryDashboardPage())),
        borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[const Icon(Icons.bar_chart),const SizedBox(width:8),
            Expanded(child:Text('Memory progress',style:Theme.of(context).textTheme.titleSmall)),const Icon(Icons.chevron_right)]),
          const SizedBox(height:12),
          if(snapshot.connectionState!=ConnectionState.done)const LinearProgressIndicator()
          else ...[_MemoryBar(stats:stats),const SizedBox(height:8),Text(stats.memorized.toString()+' memorized · '+stats.records.length.toString()+' practiced',
            style:Theme.of(context).textTheme.bodySmall)],
        ]))));
    });
  });
}

class MemoryDashboardPage extends StatefulWidget{
  const MemoryDashboardPage({super.key});
  @override
  State<MemoryDashboardPage> createState()=>_MemoryDashboardPageState();
}
class _MemoryDashboardPageState extends State<MemoryDashboardPage>{
  final _service=WordMistakeService();
  bool _ready=false;
  String? _pair,_topic;
  MemorySkill? _skill;
  int _days=14;
  @override
  void initState(){
    super.initState();
    Future.wait([_service.ready,TopicService().ready]).then((_){if(mounted)setState(()=>_ready=true);});
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Memory progress'),centerTitle:true),
    body:!_ready?const Center(child:CircularProgressIndicator()):ListenableBuilder(listenable:_service,builder:(context,_){
      final all=MemoryStatistics(_service.memoryRecords);
      final pairs=all.byPair.keys.toList()..sort();
      final pairScope=all.filter(pair:_pair);
      final topics=pairScope.byTopic.keys.toList()..sort((a,b)=>_topicName(a).compareTo(_topicName(b)));
      final base=all.filter(pair:_pair,categories:_topic==null?null:{_topic!});
      final stats=base.filter(skill:_skill);
      Widget section(String title)=>Padding(padding:const EdgeInsets.only(top:24,bottom:10),child:Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w600)));
      return ListView(padding:const EdgeInsets.fromLTRB(20,8,20,28),children:[
        DropdownButton<String?>(isExpanded:true,value:pairs.contains(_pair)?_pair:null,
          items:[const DropdownMenuItem<String?>(value:null,child:Text('All practiced language pairs')),
            for(final p in pairs) DropdownMenuItem<String?>(value:p,child:Text(_pairName(p),overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>setState((){_pair=v;_topic=null;})),
        DropdownButton<String?>(isExpanded:true,value:topics.contains(_topic)?_topic:null,
          items:[const DropdownMenuItem<String?>(value:null,child:Text('All topics')),
            for(final t in topics) DropdownMenuItem<String?>(value:t,child:Text(_topicName(t),overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>setState(()=>_topic=v)),
        DropdownButton<MemorySkill?>(isExpanded:true,value:_skill,
          items:[const DropdownMenuItem<MemorySkill?>(value:null,child:Text('All skills · combined')),
            for(final s in MemorySkill.values)DropdownMenuItem<MemorySkill?>(value:s,child:Text(s.label))],
          onChanged:(v)=>setState(()=>_skill=v)),
        const SizedBox(height:12),
        Row(children:[
          _Metric(label:'Practiced',value:stats.records.length.toString()),
          _Metric(label:'Accuracy',value:_percent(stats.accuracy)),
          _Metric(label:'Attempts',value:stats.attempts.toString()),
        ]),
        section('Memory status · 2 + 2'),
        _MemoryBar(stats:stats,height:15),
        const SizedBox(height:12),
        Wrap(spacing:14,runSpacing:8,children:[
          _Legend(color:_green,label:'Memorized',count:stats.memorized),
          _Legend(color:_yellow,label:'Learning',count:stats.learning),
          _Legend(color:_red,label:'Not memorized',count:stats.notMemorized),
        ]),
        section('Daily practice'),
        Row(mainAxisAlignment:MainAxisAlignment.end,children:[
          for(final d in [7,14,30]) Padding(padding:const EdgeInsets.only(left:4),child:ChoiceChip(label:Text(d.toString()+'d'),selected:_days==d,onSelected:(_)=>setState(()=>_days=d))),
        ]),
        _ActivityChart(stats:stats,days:_days),
        const SizedBox(height:8),const Text('Green: correct · Red: incorrect',style:TextStyle(fontSize:11)),
        section('Skill profile'),
        _SkillProfile(stats:base),
        section('By skill · independent mastery'),
        for(final e in base.bySkill.entries) ...[
          _Breakdown(label:e.key.label,stats:e.value),
          Padding(padding:const EdgeInsets.only(bottom:12),child:Text(
            'Correct: '+e.value.correct.toString()+' · Incorrect: '+e.value.wrong.toString()+
            ' · Assisted: '+e.value.assisted.toString()+' · Mastery: '+_percent(e.value.records.isEmpty?null:e.value.memorized/e.value.records.length),
            style:Theme.of(context).textTheme.labelSmall)),
        ],
        section('By language pair'),
        if(stats.byPair.isEmpty)const Text('No matching practice yet.'),
        for(final e in stats.byPair.entries)_Breakdown(label:_pairName(e.key),stats:e.value),
        section('By topic'),
        for(final e in stats.byTopic.entries)_Breakdown(label:_topicName(e.key),stats:e.value),
        const SizedBox(height:16),
        Text('Accuracy uses scored attempts only. Assisted attempts: '+stats.assisted.toString()+'. A word can appear in more than one topic; topic totals may overlap. Older aggregate history does not prove a dated recall sequence.'),
      ]);
    }));
}
class _Metric extends StatelessWidget{
  const _Metric({required this.label,required this.value});
  final String label,value;
  @override
  Widget build(BuildContext context)=>Expanded(child:Card(elevation:0,child:Padding(padding:const EdgeInsets.symmetric(vertical:12,horizontal:3),child:Column(children:[
    Text(value,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w600)),
    Text(label,textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelSmall),
  ]))));
}
class _Legend extends StatelessWidget{
  const _Legend({required this.color,required this.label,required this.count});
  final Color color;
  final String label;
  final int count;
  @override
  Widget build(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[
    Icon(Icons.circle,size:10,color:color),const SizedBox(width:5),Text(label+' '+count.toString(),style:Theme.of(context).textTheme.labelSmall),
  ]);
}
class _MemoryBar extends StatelessWidget{
  const _MemoryBar({required this.stats,this.height=8});
  final MemoryStatistics stats;
  final double height;
  @override
  Widget build(BuildContext context)=>ClipRRect(borderRadius:BorderRadius.circular(10),child:SizedBox(height:height,
    child:stats.records.isEmpty?ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest):Row(children:[
      if(stats.memorized>0)Expanded(flex:stats.memorized,child:const ColoredBox(color:_green)),
      if(stats.learning>0)Expanded(flex:stats.learning,child:const ColoredBox(color:_yellow)),
      if(stats.notMemorized>0)Expanded(flex:stats.notMemorized,child:const ColoredBox(color:_red)),
    ])));
}
class _Breakdown extends StatelessWidget{
  const _Breakdown({required this.label,required this.stats});
  final String label;
  final MemoryStatistics stats;
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[Expanded(child:Text(label,style:Theme.of(context).textTheme.bodyMedium)),Text(_percent(stats.accuracy),style:Theme.of(context).textTheme.labelMedium)]),
    const SizedBox(height:5),_MemoryBar(stats:stats),
    const SizedBox(height:4),Text(stats.memorized.toString()+' mastered / '+stats.records.length.toString()+' items · '+stats.attempts.toString()+' answers',style:Theme.of(context).textTheme.labelSmall),
  ]));
}
class _ActivityChart extends StatelessWidget{
  const _ActivityChart({required this.stats,required this.days});
  final MemoryStatistics stats;
  final int days;
  @override
  Widget build(BuildContext context){
    final entries=stats.daily(days,DateTime.now()).entries.toList();
    final max=entries.fold<int>(1,(n,e)=>e.value[0]+e.value[1]>n?e.value[0]+e.value[1]:n);
    return Column(children:[
      SizedBox(height:132,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
        for(final e in entries)Expanded(child:Tooltip(message:DateFormat('dd MMM').format(e.key)+': '+e.value[0].toString()+' correct, '+e.value[1].toString()+' incorrect',child:Padding(padding:const EdgeInsets.symmetric(horizontal:1),child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
          Container(height:120*e.value[1]/max,color:_red),
          Container(height:120*e.value[0]/max,color:_green),
          if(e.value[0]+e.value[1]==0)Container(height:2,color:Theme.of(context).colorScheme.outlineVariant),
        ])))),
      ])),
      const SizedBox(height:6),
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        Text(DateFormat('dd MMM').format(entries.first.key),style:Theme.of(context).textTheme.labelSmall),
        Text(DateFormat('dd MMM').format(entries.last.key),style:Theme.of(context).textTheme.labelSmall),
      ]),
    ]);
  }
}

class _SkillProfile extends StatelessWidget{
  const _SkillProfile({required this.stats});
  final MemoryStatistics stats;
  @override Widget build(BuildContext context){
    final by=stats.bySkill;
    final measured=by.entries.where((e)=>e.value.attempts>=5).toList()
      ..sort((a,b)=>a.value.accuracy!.compareTo(b.value.accuracy!));
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(final s in MemorySkill.values) Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
        SizedBox(width:90,child:Text(s.label,style:Theme.of(context).textTheme.labelMedium)),
        Expanded(child:LinearProgressIndicator(value:by[s]!.accuracy??0,backgroundColor:Theme.of(context).colorScheme.surfaceContainerHighest)),
        const SizedBox(width:12),SizedBox(width:48,child:Text(_percent(by[s]!.accuracy),textAlign:TextAlign.end)),
      ])),
      const SizedBox(height:8),
      Text(measured.isEmpty?'Not enough scored answers to identify a weak skill (minimum 5).':
        'Suggested focus: '+measured.first.key.label+' · '+_percent(measured.first.value.accuracy)+' accuracy.'),
      const Text('Accuracy is not a CEFR level. Unpracticed skills have no score.',style:TextStyle(fontSize:11)),
      if(measured.isNotEmpty)SizedBox(height:180,child:CustomPaint(painter:_SkillRadar(
        values:MemorySkill.values.map((s)=>by[s]!.accuracy).toList(),color:Theme.of(context).colorScheme.onSurface))),
    ]);
  }
}
class _SkillRadar extends CustomPainter{
  _SkillRadar({required this.values,required this.color});
  final List<double?> values;
  final Color color;
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width/2,size.height/2),radius=math.min(size.width,size.height)*.37;
    Offset point(int i,double scale)=>center+Offset(math.sin(i*math.pi/3),-math.cos(i*math.pi/3))*radius*scale;
    final grid=Paint()..color=color.withValues(alpha:.25)..style=PaintingStyle.stroke;
    for(final scale in [.25,.5,.75,1.0]){
      final path=Path()..moveTo(point(0,scale).dx,point(0,scale).dy);
      for(var i=1;i<6;i++){final p=point(i,scale);path.lineTo(p.dx,p.dy);}path.close();canvas.drawPath(path,grid);
    }
    for(var i=0;i<6;i++){
      canvas.drawLine(center,point(i,1),grid);
      final v=values[i];
      if(v!=null){canvas.drawLine(center,point(i,v),Paint()..color=const Color(0xFFD3A41F)..strokeWidth=3);
        canvas.drawCircle(point(i,v),4,Paint()..color=const Color(0xFFD3A41F));}
      final label=TextPainter(text:TextSpan(text:MemorySkill.values[i].label,style:TextStyle(color:color,fontSize:10)),textDirection:TextDirection.ltr)..layout();
      final p=point(i,1.23);
      label.paint(canvas,Offset(p.dx-label.width/2,p.dy-label.height/2));
    }
  }
  @override bool shouldRepaint(covariant _SkillRadar oldDelegate)=>true;
}
