import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xls;

void main() => runApp(const RadQuizApp());
const pink=Color(0xffef6391);
const blue=Color(0xff5264df);
const mint=Color(0xffe6f8f6);
const langs={'en':'🇺🇸 English (US)','it':'🇮🇹 Italiano','es':'🇪🇸 Español','fr':'🇫🇷 Français','de':'🇩🇪 Deutsch'};
const strings=<String,List<String>>{
 'play':["Let's Play","Giochiamo","¡A jugar!","Jouons !","Los geht’s!"],
 'subtitle':['Be the first!','Arriva primo!','¡Sé el primero!','Sois le premier !','Sei der Erste!'],
 'review':['Review mode','Ripasso','Repaso','Révision','Wiederholung'],
 'exam':['Exam practice','Simulazione esame','Simulacro','Examen blanc','Probeprüfung'],
 'duel':['Challenge a classmate','Sfida un compagno','Reta a un compañero','Défie un camarade','Fordere jemanden heraus'],
 'rank':['Leaderboard','Classifica','Clasificación','Classement','Rangliste'],
 'today':['Today','Oggi','Hoy','Aujourd’hui','Heute'],
 'week':['Week','Settimana','Semana','Semaine','Woche'],
 'all':['All Time','Sempre','Histórico','Tout le temps','Gesamt'],
 'continue':['Continue with','Continua con','Continuar con','Continuer avec','Weiter mit'],
 'apple':['Continue with Apple','Continua con Apple','Continuar con Apple','Continuer avec Apple','Weiter mit Apple'],
 'google':['Continue with Google','Continua con Google','Continuar con Google','Continuer avec Google','Weiter mit Google'],
 'facebook':['Continue with Facebook','Continua con Facebook','Continuar con Facebook','Continuer avec Facebook','Weiter mit Facebook'],
 'phone':['or sign in via phone number','oppure accedi con il numero di telefono','o entra con tu teléfono','ou via ton numéro de téléphone','oder mit Telefonnummer anmelden'],
 'terms':['By continuing, you enter the practice app','Continuando accedi all’app di studio','Al continuar accedes a la app de estudio','En continuant, vous accédez à l’application','Weiter zur Lern-App'],
 'language':['App Language','Lingua app','Idioma de la app','Langue de l’application','App-Sprache'],
 'profile':['Profile','Profilo','Perfil','Profil','Profil'],
 'import':['Import question pack','Importa domande','Importar preguntas','Importer des questions','Fragen importieren'],
 'logout':['Sign out','Esci','Cerrar sesión','Déconnexion','Abmelden'],
 'next':['Next','Avanti','Siguiente','Suivant','Weiter'],
 'finish':['Finish','Termina','Finalizar','Terminer','Beenden'],
 'score':['Score','Punteggio','Puntuación','Score','Punktzahl'],
 'correct':['Correct answer','Risposta corretta','Respuesta correcta','Bonne réponse','Richtige Antwort'],
 'back':['Back to home','Torna alla home','Volver al inicio','Retour à l’accueil','Zur Startseite'],
 'empty':['No completed sessions yet','Nessuna sessione completata','Sin sesiones completadas','Aucune session terminée','Noch keine abgeschlossenen Runden'],
 'local':['Local practice scores only','Solo punteggi locali','Solo resultados locales','Scores locaux uniquement','Nur lokale Ergebnisse'],
 'you':['You','Tu','Tú','Toi','Du'],
 'pending':['Online challenges are not connected yet.','Sfide online non ancora collegate.','Retos en línea aún no conectados.','Défis en ligne non connectés.','Online-Duelle noch nicht verbunden.'],
 'level':['Level','Livello','Nivel','Niveau','Stufe'],
 'packs':['Question packs','Pacchetti domande','Paquetes de preguntas','Lots de questions','Fragenpakete'],
 'error':['Invalid question pack','Pacchetto non valido','Paquete no válido','Lot non valide','Ungültiges Fragenpaket'],
 'questions':['questions','domande','preguntas','questions','Fragen'],
 'saved':['Imported','Importato','Importado','Importé','Importiert'],
 'favorites':['Review incorrect answers','Ripassa gli errori','Repasar errores','Revoir les erreurs','Fehler wiederholen'],
 'none':['No incorrect answers yet','Nessun errore ancora','Aún sin errores','Aucune erreur','Noch keine Fehler'],
};
String xlsxToJson(List<int> bytes){
 final table=xls.Excel.decodeBytes(bytes).tables['Questions'];
 if(table==null||table.rows.length<2)throw const FormatException('Missing Questions sheet');
 String cell(xls.Data? d){final v=d?.value;if(v is xls.FormulaCellValue)throw const FormatException('Formulas not supported');return v==null?'':v is xls.TextCellValue?v.value.toString():v.toString();}
 final headers=table.rows.first.map(cell).toList();
 const required=['question_id','question','option_a','option_b','option_c','option_d','correct_option'];
 if(required.any((k)=>headers.where((h)=>h==k).length!=1))throw const FormatException('Invalid headers');
 final rows=<Map<String,String>>[];
 for(final row in table.rows.skip(1)){
 final values=row.map(cell).toList();
 if(values.every((v)=>v.trim().isEmpty))continue;
 rows.add({for(int i=0;i<headers.length;i++)if(headers[i].isNotEmpty)headers[i]:i<values.length?values[i]:''});
 }
 return jsonEncode({'schema_version':1,'questions':rows});
}
class Q {
 final String id,question,explanation; final List<String> options; final int answer;
 const Q(this.id,this.question,this.options,this.answer,this.explanation);
 factory Q.fromJson(Map<String,dynamic> x){
 final a=['A','B','C','D'].indexOf((x['correct_option']??'').toString().toUpperCase());
 final id=x['question_id']?.toString()??'';
 final question=x['question']?.toString()??'';
 final o=['a','b','c','d'].map((k)=>x['option_$k']?.toString()??'').toList();
 if(a<0||id.trim().isEmpty||question.trim().isEmpty||o.any((v)=>v.trim().isEmpty)||o.toSet().length!=4) throw const FormatException('Invalid question');
 return Q(id,question,o,a,x['explanation']?.toString()??'');
 }
}
const starter=[
 Q('a1','Which bone is located in the thigh?',['Femur','Humerus','Radius','Ulna'],0,'The femur is the thigh bone.'),
 Q('a2','Which anatomical plane divides the body into left and right portions?',['Coronal','Sagittal','Transverse','Oblique'],1,'The sagittal plane separates left and right portions.'),
 Q('a3','Which structure connects the upper limb to the trunk?',['Patella','Tibia','Pectoral girdle','Pelvic girdle'],2,'The pectoral girdle connects the upper limb to the trunk.'),
];
class RadQuizApp extends StatefulWidget {
 const RadQuizApp({super.key});
 @override State<RadQuizApp> createState()=>_RadQuizAppState();
}
class _RadQuizAppState extends State<RadQuizApp>{
 String lang='en';
 bool signed=false;
 int tab=2,period=0;
 List<Q> questions=[...starter],wrong=[];
 List<Map<String,dynamic>> scores=[];
 String? rawPack;
 @override void initState(){super.initState();load();}
 Future<void> load()async{
 final p=await SharedPreferences.getInstance();if(!mounted)return;
 setState((){
 lang=langs.containsKey(p.getString('rad.locale'))?p.getString('rad.locale')!:'en';
 rawPack=p.getString('rad.pack');
 try{if(rawPack!=null)questions=decodePack(rawPack!);}catch(_){}
 try{scores=(jsonDecode(p.getString('rad.scores')??'[]') as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();}catch(_){}
 final ids=p.getStringList('rad.wrong')??[];wrong=questions.where((q)=>ids.contains(q.id)).toList();
 });
 }
 String t(String key)=>strings[key]?[langs.keys.toList().indexOf(lang)]??key;
 List<Q> decodePack(String raw){
 final d=jsonDecode(raw);final rows=d is List?d:(d as Map)['questions'];
 if(rows is! List||rows.isEmpty)throw const FormatException('Empty pack');
 final qs=rows.map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 if(qs.map((q)=>q.id).toSet().length!=qs.length)throw const FormatException('Duplicate ID');
 return qs;
 }
 Future<void> importPack(BuildContext c)async{
 try{
 final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json','xlsx'],withData:true);
 if(f==null)return;final Uint8List? bytes=f.files.single.bytes;
 if(bytes==null)throw const FormatException('Missing bytes');
 final raw=f.files.single.extension?.toLowerCase()=='xlsx'?xlsxToJson(bytes):utf8.decode(bytes);final qs=decodePack(raw);final p=await SharedPreferences.getInstance();
 await p.setString('rad.pack',raw);await p.remove('rad.wrong');
 if(!mounted)return;setState((){questions=qs;wrong=[];rawPack=raw;});
 if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('${t("saved")}: ${qs.length}')));
 }catch(_){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('error'))));}
 }
 Future<void> saveLocale(String v)async{setState(()=>lang=v);final p=await SharedPreferences.getInstance();await p.setString('rad.locale',v);}
 Future<void> start(BuildContext c,bool exam,{List<Q>? subset})async{
 final qs=subset??questions;if(qs.isEmpty){ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('none'))));return;}
 final result=await Navigator.of(c).push<Map<String,dynamic>>(MaterialPageRoute(builder:(_)=>QuizScreen(qs:qs,exam:exam,t:t)));
 if(result==null||!mounted)return;
 final missed=result['wrong'] as List<Q>;
 setState((){final attempted=qs.map((q)=>q.id).toSet();wrong=[...wrong.where((q)=>!attempted.contains(q.id)),...missed];scores.add({'score':result['score'],'total':qs.length,'date':DateTime.now().toIso8601String()});});
 final p=await SharedPreferences.getInstance();await p.setString('rad.scores',jsonEncode(scores));await p.setStringList('rad.wrong',wrong.map((q)=>q.id).toList());
 }
 @override Widget build(BuildContext context)=>MaterialApp(title:'RadQuiz',debugShowCheckedModeBanner:false,
 locale:lang=='en'?const Locale('en','US'):Locale(lang),supportedLocales:const [Locale('en','US'),Locale('it'),Locale('es'),Locale('fr'),Locale('de')],
 localizationsDelegates:GlobalMaterialLocalizations.delegates,
 theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:pink),scaffoldBackgroundColor:Colors.white,fontFamily:'Poppins'),
 home:Builder(builder:(c)=>signed?shell(c):login(c)));
 Widget login(BuildContext c)=>Scaffold(body:Container(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff3295e9),Color(0xff5265db)])),child:SafeArea(child:LayoutBuilder(builder:(c,b)=>SingleChildScrollView(child:ConstrainedBox(constraints:BoxConstraints(minHeight:b.maxHeight),child:Padding(padding:const EdgeInsets.fromLTRB(26,12,26,22),child:Column(children:[
 SizedBox(height:b.maxHeight*.22),Container(width:double.infinity,padding:const EdgeInsets.symmetric(vertical:25),decoration:const BoxDecoration(gradient:RadialGradient(colors:[Color(0xffb3ddff),Color(0x003c8de9)],radius:.68)),child:Transform.rotate(angle:-.055,child:Column(children:[logo('TRIVIA',58),logo('GAME',38)]))),
 SizedBox(height:b.maxHeight*.105),Text(t('continue'),style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w500)),const SizedBox(height:14),
 auth('apple',Icons.apple,Colors.black),auth('google',Icons.g_mobiledata,Colors.blue),auth('facebook',Icons.facebook,Colors.blue),
 TextButton(onPressed:enter,child:Text(t('phone'),style:const TextStyle(color:Color(0xffe4eeff),fontSize:12))),
 const SizedBox(height:24),Text(t('terms'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffe4eeff),fontSize:10)),
 ]))))))));
 Widget logo(String s,double size)=>Stack(alignment:Alignment.center,children:[
 Text(s,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=9..color=const Color(0xff067d8e),shadows:const [Shadow(color:Colors.black54,offset:Offset(-4,7),blurRadius:5)])),
 Text(s,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,color:Colors.white,shadows:const [Shadow(color:Color(0xffffb853),offset:Offset(1,2))]))]);
 void enter()=>setState(()=>signed=true);
 Widget auth(String key,IconData icon,Color color)=>Padding(padding:const EdgeInsets.only(bottom:12),child:SizedBox(width:double.infinity,height:49,child:FilledButton(onPressed:enter,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Row(children:[Icon(icon,color:color,size:23),Expanded(child:Text(t(key),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:15))),const SizedBox(width:23)]))));
 Widget shell(BuildContext c)=>Scaffold(body:SafeArea(child:switch(tab){0=>profile(c),1=>packs(c),3=>rank(),4=>favorites(c),_=>home(c)}),bottomNavigationBar:Container(decoration:const BoxDecoration(border:Border(top:BorderSide(color:Color(0xfff1f1f1)))),height:66,child:SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:List.generate(5,(i)=>IconButton(tooltip:t(['profile','packs','play','rank','favorites'][i]),onPressed:()=>setState(()=>tab=i),icon:i==2?Container(width:42,height:42,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[Color(0xff9ca6e9),Color(0xfff899aa)])),child:const Icon(Icons.play_arrow_rounded,color:Colors.white)):Icon([Icons.person,Icons.library_books_outlined,Icons.play_arrow,Icons.emoji_events,Icons.favorite][i],color:tab==i?const Color(0xff333333):const Color(0xffc7c7d2))))))));
 Widget home(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,18,24,24),children:[
 Row(mainAxisAlignment:MainAxisAlignment.end,children:[IconButton(onPressed:()=>setState(()=>tab=4),icon:const Icon(Icons.favorite,color:Color(0xff00b7df))),IconButton(onPressed:()=>setState(()=>tab=0),icon:const Icon(Icons.person,color:Color(0xff00b7df)))]),
 Text(t('play'),style:const TextStyle(color:pink,fontSize:27,fontWeight:FontWeight.w700)),Text(t('subtitle'),style:const TextStyle(color:Colors.grey,fontSize:16)),const SizedBox(height:40),
 level(1,'review',[pink,const Color(0xffef8b67)],Icons.menu_book_rounded,'📚',()=>start(c,false)),
 level(2,'exam',[blue,const Color(0xff00bdeb)],Icons.play_arrow_rounded,'🩻',()=>start(c,true)),
 level(3,'duel',[const Color(0xffa38ad7),const Color(0xfff7b7e7)],Icons.people_alt_outlined,'🏆',()=>showDialog<void>(context:c,builder:(d)=>AlertDialog(title:Text(t('duel')),content:Text(t('pending')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(MaterialLocalizations.of(d).okButtonLabel))]))),
 ]);
 Widget level(int n,String key,List<Color> colors,IconData icon,String art,VoidCallback onTap)=>Padding(padding:const EdgeInsets.only(bottom:55),child:Stack(clipBehavior:Clip.none,children:[
 Material(color:Colors.transparent,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(25),child:Ink(decoration:BoxDecoration(gradient:LinearGradient(colors:colors),borderRadius:BorderRadius.circular(25),boxShadow:const [BoxShadow(color:Color(0x26000000),offset:Offset(0,8),blurRadius:12)]),height:150,width:double.infinity,padding:const EdgeInsets.fromLTRB(19,17,19,15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:35,height:35,decoration:BoxDecoration(border:Border.all(color:Colors.white54),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:Colors.white,size:21)),const Spacer(),Text('${t("level")} $n',maxLines:1,style:const TextStyle(color:Colors.white70,fontSize:15,height:1.15)),SizedBox(height:32,width:double.infinity,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(t(key),maxLines:1,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600))))])))),
 Positioned(top:-32,right:16,child:IgnorePointer(child:SizedBox(width:86,height:83,child:CustomPaint(painter:RadCardArt(n)))))]));
 Widget rank(){
 final now=DateTime.now();final filtered=scores.where((s){final d=DateTime.tryParse(s['date'].toString());return d!=null&&(period==2|| (period==0?d.year==now.year&&d.month==now.month&&d.day==now.day:now.difference(d).inDays<7));}).toList();
 final points=filtered.fold<int>(0,(a,s)=>a+(s['score'] as int)*100);
 return ListView(padding:const EdgeInsets.fromLTRB(24,30,24,20),children:[Text(t('rank'),textAlign:TextAlign.center,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w700)),const SizedBox(height:16),Row(children:List.generate(3,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(label:Center(child:Text(t(['today','week','all'][i]),style:TextStyle(fontSize:12,color:period==i?Colors.white:Colors.black))),selected:period==i,showCheckmark:false,selectedColor:pink,onSelected:(_)=>setState(()=>period=i),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(24))))))),const SizedBox(height:30),
 Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[podium(2,Colors.grey,55,false),podium(1,Colors.amber,83,filtered.isNotEmpty),podium(3,const Color(0xffad8650),55,false)]),const SizedBox(height:24),
 Text(t('local'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.grey,fontSize:12)),const SizedBox(height:14),
 if(filtered.isEmpty)Center(child:Text(t('empty')))else Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:mint,borderRadius:BorderRadius.circular(19)),child:Row(children:[const Text('1'),const SizedBox(width:15),const CircleAvatar(child:Icon(Icons.person)),const SizedBox(width:12),Expanded(child:Text(t('you'),style:const TextStyle(fontWeight:FontWeight.w600))),Text('$points')])),
 ]);
 }
 Widget podium(int n,Color color,double size,bool active)=>Column(children:[if(n==1)Icon(Icons.workspace_premium,color:color,size:29),Stack(alignment:Alignment.bottomCenter,clipBehavior:Clip.none,children:[Container(width:size+8,height:size+8,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:color,width:2)),child:CircleAvatar(backgroundColor:mint,child:Icon(active?Icons.person:Icons.person_outline,color:color,size:size*.57))),Positioned(bottom:-9,child:CircleAvatar(radius:14,backgroundColor:color,child:Text('$n',style:const TextStyle(color:Colors.white,fontSize:12))))]),const SizedBox(height:15),Text(active?t('you'):'—')]);
 Widget profile(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('profile'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),const SizedBox(height:20),ListTile(title:Text(t('language')),leading:const Icon(Icons.language),trailing:DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v!=null)saveLocale(v);})),ListTile(leading:const Icon(Icons.logout),title:Text(t('logout')),onTap:()=>setState((){signed=false;tab=2;}))]);
 Widget packs(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('packs'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),ListTile(title:Text('${questions.length} ${t("questions")}'),leading:const Icon(Icons.library_books)),FilledButton.icon(onPressed:()=>importPack(c),icon:const Icon(Icons.upload_file),label:Text('${t("import")} (JSON / XLSX)'))]);
 Widget favorites(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('favorites'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),if(wrong.isEmpty)Text(t('none'))else ...wrong.map((q)=>ListTile(title:Text(q.question))),if(wrong.isNotEmpty)FilledButton(onPressed:()=>start(c,false,subset:List.of(wrong)),child:Text(t('review')))]);
}
class QuizScreen extends StatefulWidget{
 final List<Q> qs;final bool exam;final String Function(String) t;
 const QuizScreen({super.key,required this.qs,required this.exam,required this.t});
 @override State<QuizScreen> createState()=>_QuizScreenState();
}
class _QuizScreenState extends State<QuizScreen>{
 int index=0;bool finished=false;final answers=<int,int>{};
 String t(String k)=>widget.t(k);
 @override Widget build(BuildContext context){
 final q=widget.qs[index];final selected=answers[index];final score=answers.entries.where((e)=>widget.qs[e.key].answer==e.value).length;
 return Scaffold(backgroundColor:finished?Colors.white:const Color(0xff5366de),appBar:AppBar(backgroundColor:finished?Colors.white:const Color(0xff388fe8),foregroundColor:finished?Colors.black:Colors.white,title:Text(t(widget.exam?'exam':'review'))),body:DecoratedBox(decoration:BoxDecoration(gradient:finished?null:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff388fe8),Color(0xff5863d8)])),child:SafeArea(child:Padding(padding:const EdgeInsets.all(24),child:finished?ListView(children:[Text('${t("score")}: $score / ${widget.qs.length}',style:const TextStyle(fontSize:28,fontWeight:FontWeight.bold)),...widget.qs.asMap().entries.map((e)=>ListTile(title:Text(e.value.question),subtitle:Text('${t("correct")}: ${e.value.options[e.value.answer]}\n${e.value.explanation}'),leading:Icon(answers[e.key]==e.value.answer?Icons.check_circle:Icons.cancel,color:answers[e.key]==e.value.answer?Colors.green:Colors.red))),FilledButton(onPressed:()=>Navigator.pop(context,{'score':score,'wrong':widget.qs.asMap().entries.where((e)=>answers[e.key]!=e.value.answer).map((e)=>e.value).toList()}),child:Text(t('back')))]):ListView(children:[LinearProgressIndicator(value:(index+1)/widget.qs.length),const SizedBox(height:20),Text('${index+1} / ${widget.qs.length}',style:const TextStyle(color:Colors.white70,fontSize:14)),const SizedBox(height:12),Text(q.question,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600)),const SizedBox(height:20),...List.generate(4,(i)=>Padding(padding:const EdgeInsets.only(bottom:12),child:OutlinedButton(onPressed:!widget.exam&&selected!=null?null:()=>setState(()=>answers[index]=i),style:OutlinedButton.styleFrom(backgroundColor:!widget.exam&&selected!=null&&i==q.answer?const Color(0xffd5c51b):selected==i?(!widget.exam?Colors.red.shade100:Colors.blue.shade100):Colors.white,disabledBackgroundColor:!widget.exam&&selected!=null&&i==q.answer?const Color(0xffd5c51b):Colors.white,foregroundColor:blue,disabledForegroundColor:blue,side:BorderSide.none,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),padding:const EdgeInsets.all(18)),child:Text(q.options[i])))),if(!widget.exam&&selected!=null)Text(q.explanation,style:const TextStyle(color:Colors.white)),const SizedBox(height:18),FilledButton(onPressed:selected==null?null:()=>setState((){if(index==widget.qs.length-1){finished=true;}else{index++;}}),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:blue,disabledBackgroundColor:Colors.white38),child:Text(t(index==widget.qs.length-1?'finish':'next')))])))));
 }
}

class RadCardArt extends CustomPainter {
 final int kind;
 RadCardArt(this.kind);
 @override void paint(Canvas canvas, Size size) {
  canvas.save();canvas.scale(size.width/86,size.height/83);
  final shadow=Paint()..color=const Color(0x33000000)..maskFilter=const MaskFilter.blur(BlurStyle.normal,4);
  canvas.drawOval(const Rect.fromLTWH(8,67,70,10),shadow);
  void box(Rect rect, Color a,Color b,double radius){
   canvas.drawRRect(RRect.fromRectAndRadius(rect,Radius.circular(radius)),Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[a,b]).createShader(rect));
  }
  if(kind==1){
   for(int i=0;i<3;i++){
    canvas.save();canvas.translate(42,59-i*17.0);canvas.rotate(i.isEven?-.10:.12);
    final col=[const Color(0xff16c6df),const Color(0xffffb72b),const Color(0xfff45a91)][i];
    box(const Rect.fromLTWH(-30,-9,60,19),col,const Color(0xff263c7a),4);
    box(const Rect.fromLTWH(-25,-5,49,10),const Color(0xfffffff0),const Color(0xffded8cb),2);
    canvas.drawLine(const Offset(-20,-1),const Offset(20,-1),Paint()..color=const Color(0xffc2b9ae)..strokeWidth=1);
    canvas.restore();
   }
  } else if(kind==2){
   canvas.save();canvas.translate(43,38);canvas.rotate(.15);
   box(const Rect.fromLTWH(-28,-33,56,66),const Color(0xffb7e5ff),const Color(0xff29438a),7);
   box(const Rect.fromLTWH(-23,-28,46,56),const Color(0xff314978),const Color(0xff12203a),4);
   final bone=Paint()..color=const Color(0xffd7efff)..strokeWidth=3.0..strokeCap=StrokeCap.round;
   canvas.drawLine(const Offset(0,-20),const Offset(0,21),bone);
   for(int i=0;i<5;i++){
    double y=-17+i*7.0;
    for(final d in [-1,1]){final path=Path()..moveTo(0,y)..quadraticBezierTo(16.0*d,y-7,18.0*d,y+1)..quadraticBezierTo(17.0*d,y+6,3.0*d,y+7);canvas.drawPath(path,Paint()..color=const Color(0xffb2ddfb)..style=PaintingStyle.stroke..strokeWidth=2);}
   }canvas.restore();
  } else {
   final gold=Paint()..shader=const LinearGradient(colors:[Color(0xfffff193),Color(0xfff1a111)]).createShader(const Rect.fromLTWH(10,8,66,65));
   for(final d in [-1,1]){
    final p=Path()..moveTo(43+20.0*d,18)..cubicTo(43+41.0*d,13,43+37.0*d,43,43+12.0*d,43);
    canvas.drawPath(p,Paint()..color=const Color(0xffe6a51a)..style=PaintingStyle.stroke..strokeWidth=7);
   }
   final cup=Path()..moveTo(18,10)..lineTo(68,10)..lineTo(64,31)..quadraticBezierTo(60,49,47,50)..lineTo(47,64)..lineTo(61,67)..lineTo(61,73)..lineTo(25,73)..lineTo(25,67)..lineTo(39,64)..lineTo(39,50)..quadraticBezierTo(25,49,22,31)..close();
   canvas.drawPath(cup,gold);canvas.drawCircle(const Offset(43,28),10,Paint()..color=const Color(0xffffe485));canvas.drawCircle(const Offset(43,28),5,Paint()..color=const Color(0xfff3b326));
  }
  canvas.restore();
 }
 @override bool shouldRepaint(covariant RadCardArt oldDelegate)=>oldDelegate.kind!=kind;
}
