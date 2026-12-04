import 'dart:async';
import 'radiology_online.dart';
import 'package:app_links/app_links.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xls;

void main() => runApp(const RadQuizApp(enableLinks:true));
const pink=Color(0xffef6391);
const blue=Color(0xff5264df);
const mint=Color(0xffeef4ff);
const langs={'en':'🇺🇸 English (US)','it':'🇮🇹 Italiano','es':'🇪🇸 Español','fr':'🇫🇷 Français','de':'🇩🇪 Deutsch'};
const strings=<String,List<String>>{
 'play':["Let's Play","Giochiamo","¡A jugar!","Jouons !","Los geht’s!"],
 'subtitle':['Be the first!','Arriva primo!','¡Sé el primero!','Sois le premier !','Sei der Erste!'],
 'review':['Review mode','Ripasso','Repaso','Révision','Wiederholung'],
 'exam':['Exam practice','Simulazione esame','Simulacro','Examen blanc','Probeprüfung'],
 'duel':['Competitive','Competizione','Competición','Compétition','Wettbewerb'],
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
 'library':['Saved questions','Domande salvate','Preguntas guardadas','Questions enregistrées','Gespeicherte Fragen'],
 'save':['Save question','Salva domanda','Guardar pregunta','Enregistrer la question','Frage speichern'],
 'unsave':['Remove saved question','Rimuovi domanda salvata','Quitar pregunta guardada','Retirer la question','Frage entfernen'],
 'nosaved':['No saved questions yet','Nessuna domanda salvata','Sin preguntas guardadas','Aucune question enregistrée','Keine gespeicherten Fragen'],
 'mistakes':['Incorrect answers','Risposte sbagliate','Respuestas incorrectas','Réponses incorrectes','Falsche Antworten'],
 'practice':['Start quiz','Inizia quiz','Iniciar quiz','Commencer','Quiz starten'],
 'setup':['Quiz settings','Impostazioni quiz','Ajustes del quiz','Réglages du quiz','Quiz-Einstellungen'],
 'timed':['Time limit','Limite di tempo','Límite de tiempo','Limite de temps','Zeitlimit'],
 'perquestion':['Seconds per question','Secondi per domanda','Segundos por pregunta','Secondes par question','Sekunden pro Frage'],
 'count':['Number of questions','Numero di domande','Número de preguntas','Nombre de questions','Anzahl der Fragen'],
 'allquestions':['All questions','Tutte le domande','Todas las preguntas','Toutes les questions','Alle Fragen'],
 'reviewdesc':['Learn at your pace. Get the correct answer and explanation after each response.','Studia al tuo ritmo. Soluzioni e spiegazioni dopo ogni risposta.','Estudia a tu ritmo con soluciones inmediatas.','Apprenez à votre rythme avec correction immédiate.','Lerne in deinem Tempo mit sofortiger Erklärung.'],
 'examdesc':['Practice for your final exam. Answers and explanations appear only after submission.','Simula l’esame finale. Soluzioni e spiegazioni solo alla consegna.','Simula el examen. Soluciones solo al finalizar.','Simulez l’examen. Corrections uniquement à la fin.','Simuliere die Prüfung. Lösungen erst am Ende.'],
 'dueldesc':['Two classmates, one device. Same questions and time limit. Most correct answers wins; fastest time breaks ties.','Due compagni, un dispositivo. Stesse domande e tempo. Vince chi risponde meglio, a parità chi è più veloce.','Dos compañeros, un dispositivo. Gana quien acierte más; desempata el tiempo.','Deux étudiants, un appareil. Le score prime, puis le temps.','Zwei Lernende, ein Gerät. Richtige Antworten entscheiden, dann die Zeit.'],
 'competitive':['Competitive','Competizione','Competición','Compétition','Wettbewerb'],
 'mode':['Mode','Modalità','Modo','Mode','Modus'],
 'skip':['Skip question','Salta domanda','Saltar pregunta','Passer la question','Frage überspringen'],
 'timeout':['Time is up','Tempo scaduto','Tiempo agotado','Temps écoulé','Zeit abgelaufen'],
 'results':['Quiz results','Risultati quiz','Resultados','Résultats','Quiz-Ergebnis'],
 'player1':['Player 1','Giocatore 1','Jugador 1','Joueur 1','Spieler 1'],
 'player2':['Player 2','Giocatore 2','Jugador 2','Joueur 2','Spieler 2'],
 'handoff':['Pass the phone to Player 2','Passa il telefono al giocatore 2','Pasa el teléfono al jugador 2','Passez le téléphone au joueur 2','Gib das Gerät an Spieler 2'],
 'ready':['Ready to play','Pronto a giocare','Listo para jugar','Prêt à jouer','Spielbereit'],
 'winner':['Winner','Vincitore','Ganador','Vainqueur','Gewinner'],
 'tie':['Tie','Pareggio','Empate','Égalité','Unentschieden'],
 'elapsed':['Time','Tempo','Tiempo','Temps','Zeit'],
 'youranswer':['Your answer','La tua risposta','Tu respuesta','Votre réponse','Deine Antwort'],
 'unanswered':['Unanswered','Non risposta','Sin respuesta','Sans réponse','Unbeantwortet'],
 'history':['Practice history','Storico sessioni','Historial','Historique','Verlauf'],
 'create':['Create question','Crea domanda','Crear pregunta','Créer une question','Frage erstellen'],
 'question':['Question','Domanda','Pregunta','Question','Frage'],
 'option':['Option','Opzione','Opción','Option','Option'],
 'explanation':['Explanation','Spiegazione','Explicación','Explication','Erklärung'],
 'add':['Add to question bank','Aggiungi al database','Añadir al banco','Ajouter à la banque','Zur Sammlung hinzufügen'],
 'invalid':['Complete all fields with distinct answers.','Compila i campi con risposte distinte.','Completa los campos con respuestas distintas.','Complétez les champs avec des réponses distinctes.','Fülle alle Felder mit unterschiedlichen Antworten aus.'],
 'cancel':['Cancel','Annulla','Cancelar','Annuler','Abbrechen'],
 'stats':['Statistics','Statistiche','Estadísticas','Statistiques','Statistik'],
 'cloud':['Online account and backup','Account online e backup','Cuenta y copia de seguridad','Compte et sauvegarde','Online-Konto und Sicherung'],
 'categoryStats':['By topic','Per argomento','Por tema','Par thème','Nach Thema'],
 'due':['Review due','Ripasso in scadenza','Repaso pendiente','Révision due','Fällige Wiederholung'],
 'weak':['Most missed','Più sbagliate','Más falladas','Les plus ratées','Häufigste Fehler'],
 'accuracy':['Accuracy','Accuratezza','Precisión','Précision','Genauigkeit'],
 'attempts':['Attempts','Tentativi','Intentos','Tentatives','Versuche'],
 'errors':['Errors','Errori','Errores','Erreurs','Fehler'],
 'retained':['Retained','Consolidate','Retenidas','Retenues','Gefestigt'],
 'new':['New','Nuove','Nuevas','Nouvelles','Neu'],
 'learning':['Learning','Da imparare','Aprendiendo','Apprentissage','Lernen'],
 'developing':['Developing','In sviluppo','En desarrollo','En cours','Entwicklung'],
 'consolidating':['Consolidating','Consolidamento','Consolidando','Consolidation','Festigung'],
 'online':['Online challenge','Sfida online','Reto en línea','Défi en ligne','Online-Duell'],
 'smart':['Smart review','Ripasso intelligente','Repaso inteligente','Révision intelligente','Intelligente Wiederholung'],
 'onlinepending':['Local competition only. Online classmates and invite links are not connected.','Competizione locale. Sfide online e inviti non collegati.','Competición local. Sin invitaciones en línea.','Compétition locale. Invitations en ligne indisponibles.','Lokaler Wettbewerb. Online-Einladungen nicht verbunden.'],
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
 final String id,question,explanation,category; final List<String> options; final int answer;
 String get bookmarkKey=>jsonEncode([id,question,options,answer]);
 Map<String,dynamic> toJson()=>{'question_id':id,'question':question,'option_a':options[0],'option_b':options[1],'option_c':options[2],'option_d':options[3],'correct_option':['A','B','C','D'][answer],'explanation':explanation,'category':category};
 const Q(this.id,this.question,this.options,this.answer,this.explanation,{this.category='General'});
 factory Q.fromJson(Map<String,dynamic> x){
 final a=['A','B','C','D'].indexOf((x['correct_option']??'').toString().toUpperCase());
 final id=x['question_id']?.toString()??'';
 final question=x['question']?.toString()??'';
 final o=['a','b','c','d'].map((k)=>x['option_$k']?.toString()??'').toList();
 if(a<0||id.trim().isEmpty||question.trim().isEmpty||o.any((v)=>v.trim().isEmpty)||o.toSet().length!=4) throw const FormatException('Invalid question');
 return Q(id,question,o,a,x['explanation']?.toString()??'',category:x['category']?.toString().trim().isNotEmpty==true?x['category'].toString():'General');
 }
}
const starter=[
 Q('a1','Which bone is located in the thigh?',['Femur','Humerus','Radius','Ulna'],0,'The femur is the thigh bone.'),
 Q('a2','Which anatomical plane divides the body into left and right portions?',['Coronal','Sagittal','Transverse','Oblique'],1,'The sagittal plane separates left and right portions.'),
 Q('a3','Which structure connects the upper limb to the trunk?',['Patella','Tibia','Pectoral girdle','Pelvic girdle'],2,'The pectoral girdle connects the upper limb to the trunk.'),
];
class RadQuizApp extends StatefulWidget {
 final bool enableLinks;
 const RadQuizApp({super.key,this.enableLinks=false});
 @override State<RadQuizApp> createState()=>_RadQuizAppState();
}
class _RadQuizAppState extends State<RadQuizApp>{
 String lang='en';
 bool signed=false;
 int tab=2,period=0;
 List<Q> questions=[...starter],wrong=[],bookmarks=[];
 int libraryTab=0;
 Map<String,Recall> recall={};
 final navKey=GlobalKey<NavigatorState>();StreamSubscription<Uri>? links;String? lastLink;
 List<Map<String,dynamic>> scores=[];
 String? rawPack;
 @override void initState(){super.initState();load();if(widget.enableLinks){links=AppLinks().uriLinkStream.listen((uri){if(uri.scheme=='radiologytrivia'&&uri.host=='duel'&&uri.pathSegments.length==1&&uri.toString()!=lastLink){lastLink=uri.toString();WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)navKey.currentState?.push<void>(MaterialPageRoute(builder:(_)=>onlineScreen(initialInvite:uri.toString())));});}},onError:(_){ });}}
 @override void dispose(){links?.cancel();super.dispose();}
 Future<void> load()async{
 final p=await SharedPreferences.getInstance();if(!mounted)return;
 setState((){
 lang=langs.containsKey(p.getString('rad.locale'))?p.getString('rad.locale')!:'en';
 rawPack=p.getString('rad.pack');
 try{if(rawPack!=null)questions=decodePack(rawPack!);}catch(_){}
 try{scores=(jsonDecode(p.getString('rad.scores')??'[]') as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();}catch(_){}
 try{final rows=jsonDecode(p.getString('rad.recall')??'{}') as Map;recall=rows.map((k,v)=>MapEntry(k.toString(),Recall.fromJson(Map<String,dynamic>.from(v as Map))));}catch(_){}
 final ids=p.getStringList('rad.wrong')??[];wrong=questions.where((q)=>ids.contains(q.id)).toList();
 try{final rows=jsonDecode(p.getString('rad.bookmarks')??'[]') as List;bookmarks=rows.map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();}catch(_){}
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
 bool isSaved(Q q)=>bookmarks.any((v)=>v.bookmarkKey==q.bookmarkKey);
 Future<void> toggleSave(Q q)async{
 setState((){if(isSaved(q)){bookmarks.removeWhere((v)=>v.bookmarkKey==q.bookmarkKey);}else{bookmarks.add(q);}});
 final p=await SharedPreferences.getInstance();await p.setString('rad.bookmarks',jsonEncode(bookmarks.map((v)=>v.toJson()).toList()));
 }
 List<Q> get missedQuestions=>questions.where((q)=>(recall[q.bookmarkKey]?.errors??0)>0||wrong.any((w)=>w.bookmarkKey==q.bookmarkKey)).toList()..sort((a,b)=>(recall[b.bookmarkKey]?.errors??0).compareTo(recall[a.bookmarkKey]?.errors??0));
 List<Q> get dueQuestions=>questions.where((q){final v=recall[q.bookmarkKey];return v!=null&&!v.due.isAfter(DateTime.now());}).toList()..sort((a,b)=>recall[a.bookmarkKey]!.due.compareTo(recall[b.bookmarkKey]!.due));
 Map<String,dynamic> exportProgress()=>{'schema_version':1,'questions':questions.map((q)=>q.toJson()).toList(),'bookmarks':bookmarks.map((q)=>q.toJson()).toList(),'wrong':wrong.map((q)=>q.id).toList(),'scores':scores,'recall':recall.map((k,v)=>MapEntry(k,v.toJson()))};
 Future<void> restoreProgress(Map<String,dynamic> v)async{
 if(v['schema_version']!=1)throw const FormatException('Unknown backup format');
 final pack=jsonEncode({'schema_version':1,'questions':v['questions']});final qs=decodePack(pack);
 final saved=(v['bookmarks'] as List).map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 final bad=(v['wrong'] as List).cast<String>();
 final histories=(v['scores'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
 for(final h in histories){if(h['score'] is! int||h['total'] is! int||h['date'] is! String||DateTime.tryParse(h['date'])==null||h['score']<0||h['score']>h['total'])throw const FormatException('Invalid score history');}
 final progress=(v['recall'] as Map).map((k,e)=>MapEntry(k.toString(),Recall.fromJson(Map<String,dynamic>.from(e as Map))));
 for(final entry in progress.values){if(entry.attempts<0||entry.errors<0||entry.errors>entry.attempts||entry.stage<0||entry.stage>5)throw const FormatException('Invalid review history');}
 final p=await SharedPreferences.getInstance();await p.setString('rad.pack',pack);await p.setString('rad.bookmarks',jsonEncode(saved.map((q)=>q.toJson()).toList()));await p.setStringList('rad.wrong',bad);await p.setString('rad.scores',jsonEncode(histories));await p.setString('rad.recall',jsonEncode(progress.map((k,e)=>MapEntry(k,e.toJson()))));
 if(mounted)setState((){questions=qs;rawPack=pack;bookmarks=saved;wrong=qs.where((q)=>bad.contains(q.id)).toList();scores=histories;recall=progress;});
 }
 OnlineScreen onlineScreen({String? initialInvite})=>OnlineScreen(questions:questions.map((q)=>q.toJson()).toList(),t:t,initialInvite:initialInvite,exportProgress:exportProgress,restoreProgress:restoreProgress);
 Future<void> openOnline(BuildContext c)async{await navKey.currentState?.push<void>(MaterialPageRoute(builder:(_)=>onlineScreen()));}
 void openStats(BuildContext c){Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>StatefulBuilder(builder:(inner,refresh)=>Scaffold(appBar:AppBar(title:Text(t('stats'))),body:SafeArea(child:statistics(inner,refresh))))));}
 Future<void> start(BuildContext c,bool exam,{List<Q>? subset,bool competitive=false})async{
 final qs=List<Q>.of(subset??questions);if(qs.isEmpty){ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('none'))));return;}
 final mode=competitive?'duel':exam?'exam':'review';
 final result=await Navigator.of(c).push<QuizConfig>(MaterialPageRoute(builder:(_)=>SetupScreen(mode:mode,available:qs.length,t:t,onOnline:competitive?()=>openOnline(c):null)));
 if(result==null||!mounted||!c.mounted)return;
 final chosen=qs.take(result.count).toList();
 await Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>QuizScreen(qs:chosen,exam:exam,competitive:competitive,seconds:result.seconds,t:t,isSaved:isSaved,toggleSave:toggleSave,onComplete:(score,missed,elapsed)async{
 if(!mounted)return;
 setState((){final attempted=chosen.map((q)=>q.id).toSet();wrong=[...wrong.where((q)=>!attempted.contains(q.id)),...missed];final now=DateTime.now();final failures=missed.map((q)=>q.bookmarkKey).toSet();for(final q in chosen){final k=q.bookmarkKey;recall[k]=(recall[k]??Recall.fresh(now)).record(!failures.contains(k),now);}scores.add({'score':score,'total':chosen.length,'date':DateTime.now().toIso8601String(),'mode':mode,'elapsed':elapsed});});
 final p=await SharedPreferences.getInstance();await p.setString('rad.scores',jsonEncode(scores));await p.setStringList('rad.wrong',wrong.map((q)=>q.id).toList());await p.setString('rad.recall',jsonEncode(recall.map((k,v)=>MapEntry(k,v.toJson()))));
 })));
 }
 Future<void> createQuestion(BuildContext c)async{
 final q=await Navigator.of(c).push<Q>(MaterialPageRoute(builder:(_)=>QuestionEditor(t:t)));
 if(q==null||!mounted)return;
 final next=[...questions,q];final raw=jsonEncode({'schema_version':1,'questions':next.map((v)=>v.toJson()).toList()});
 setState((){questions=next;rawPack=raw;});final p=await SharedPreferences.getInstance();await p.setString('rad.pack',raw);
 }
 @override Widget build(BuildContext context)=>MaterialApp(navigatorKey:navKey,title:'Radiology Trivia',debugShowCheckedModeBanner:false,
 locale:lang=='en'?const Locale('en','US'):Locale(lang),supportedLocales:const [Locale('en','US'),Locale('it'),Locale('es'),Locale('fr'),Locale('de')],
 localizationsDelegates:GlobalMaterialLocalizations.delegates,
 theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue),scaffoldBackgroundColor:Colors.white,fontFamily:'Poppins',appBarTheme:const AppBarTheme(backgroundColor:Colors.white,foregroundColor:Color(0xff314eae),elevation:0,centerTitle:true,titleTextStyle:TextStyle(fontFamily:'Poppins',fontWeight:FontWeight.w600,fontSize:19,color:Color(0xff314eae)))),
 home:Builder(builder:(c)=>AnnotatedRegion<SystemUiOverlayStyle>(value:SystemUiOverlayStyle(statusBarColor:Colors.transparent,statusBarIconBrightness:signed?Brightness.dark:Brightness.light,systemNavigationBarColor:signed?Colors.white:const Color(0xff5366db),systemNavigationBarIconBrightness:signed?Brightness.dark:Brightness.light,systemStatusBarContrastEnforced:false,systemNavigationBarContrastEnforced:false),child:signed?shell(c):login(c))));
 Widget login(BuildContext c)=>Scaffold(body:Container(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff378ff3),Color(0xff467ff0),Color(0xff5870ec)])),child:SafeArea(child:LayoutBuilder(builder:(c,b){
 final h=b.maxHeight<690?690.0:b.maxHeight;
 return SingleChildScrollView(child:SizedBox(height:h,width:b.maxWidth,child:Stack(alignment:Alignment.center,children:[
 Positioned(top:0,left:0,right:0,height:h*.57,child:const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(0,.35),radius:.59,colors:[Color(0xffc4e7ff),Color(0xff7eb9f2),Color(0x00378ff3)],stops:[0,.48,1])))),
 Positioned(top:h*.255,left:22,right:22,height:h*.20,child:Transform.rotate(angle:-.055,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Expanded(child:logoText('RADIOLOGY',43)),Expanded(child:logoText('TRIVIA',44))]))),
 Positioned(top:h*.5824,left:26,right:25,child:Column(children:[
 Text(t('continue'),style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w500)),const SizedBox(height:15),
 auth('apple',Icons.apple,Colors.black),auth('google',Icons.g_mobiledata,Colors.blue),auth('facebook',Icons.facebook,Colors.blue),
 SizedBox(height:32,child:TextButton(onPressed:enter,style:TextButton.styleFrom(padding:EdgeInsets.zero),child:Text(t('phone'),style:const TextStyle(color:Color(0xffe4eeff),fontSize:12)))),
 ])),
 Positioned(bottom:36,left:16,right:16,child:Text(t('terms'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffd5e5ff),fontSize:10))),
 ])));
 }))));
 Widget logoText(String label,double size)=>FittedBox(fit:BoxFit.scaleDown,child:Stack(alignment:Alignment.center,children:[
 for(int i=6;i>=1;i--)Transform.translate(offset:Offset(-i.toDouble()*.45,i.toDouble()*.9),child:Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=9..color=const Color(0xff124759)))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=7..color=const Color(0xff008da2),shadows:const [Shadow(color:Colors.black54,offset:Offset(-4,8),blurRadius:6)])),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xffffb966))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,color:Colors.white)),
 ]));
 void enter()=>setState(()=>signed=true);
 Widget auth(String key,IconData icon,Color color)=>Padding(padding:const EdgeInsets.only(bottom:14),child:SizedBox(width:double.infinity,height:49,child:FilledButton(onPressed:enter,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Row(children:[if(key=='google')const SizedBox(width:23,height:23,child:CustomPaint(painter:GoogleMark()))else Icon(icon,color:color,size:23),Expanded(child:Text(t(key),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16))),const SizedBox(width:23)]))));
 Widget shell(BuildContext c)=>Scaffold(body:SafeArea(child:switch(tab){0=>profile(c),1=>packs(c),3=>rank(c),4=>favorites(c),_=>home(c)}),bottomNavigationBar:Container(decoration:const BoxDecoration(border:Border(top:BorderSide(color:Color(0xfff1f1f1)))),height:(tab==2?48.0:78.0)+MediaQuery.paddingOf(c).bottom,child:SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:List.generate(5,(i)=>IconButton(tooltip:t(['profile','packs','play','rank','library'][i]),onPressed:()=>setState(()=>tab=i),icon:i==2?Container(width:42,height:42,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[Color(0xff9ca6e9),Color(0xfff899aa)])),child:const Icon(Icons.play_arrow_rounded,color:Colors.white)):Icon([Icons.person,Icons.library_books_outlined,Icons.play_arrow,Icons.emoji_events,Icons.favorite][i],color:tab==i?const Color(0xff333333):const Color(0xffc7c7d2))))))));
 Widget home(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,57,24,24),children:[
 Row(mainAxisAlignment:MainAxisAlignment.end,children:[roundAction(Icons.bar_chart_rounded,()=>openStats(c)),const SizedBox(width:12),roundAction(Icons.favorite,()=>setState(()=>tab=4)),const SizedBox(width:12),roundAction(Icons.person,()=>setState(()=>tab=0))]),const SizedBox(height:10),
 Text(t('play'),style:const TextStyle(color:pink,fontSize:27,fontWeight:FontWeight.w600)),Text(t('subtitle'),style:const TextStyle(color:Colors.grey,fontSize:16)),const SizedBox(height:48),
 level(1,'review',[pink,const Color(0xffef8b67)],Icons.menu_book_rounded,'📚',()=>start(c,false)),
 level(2,'exam',[blue,const Color(0xff00bdeb)],Icons.play_arrow_rounded,'🩻',()=>start(c,true)),
 level(3,'duel',[const Color(0xffa38ad7),const Color(0xfff7b7e7)],Icons.people_alt_outlined,'🏆',()=>start(c,false,competitive:true)),
 ]);
 Widget level(int n,String key,List<Color> colors,IconData icon,String art,VoidCallback onTap)=>Padding(padding:const EdgeInsets.only(bottom:65),child:Stack(clipBehavior:Clip.none,children:[
 Container(decoration:BoxDecoration(gradient:LinearGradient(colors:colors),borderRadius:BorderRadius.circular(25),boxShadow:const [BoxShadow(color:Color(0x32000000),offset:Offset(0,10),blurRadius:15,spreadRadius:-3)]),height:150,width:double.infinity,child:Material(type:MaterialType.transparency,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(25),child:Padding(padding:const EdgeInsets.fromLTRB(19,17,19,15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:35,height:35,decoration:BoxDecoration(border:Border.all(color:Colors.white54),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:Colors.white,size:21)),const Spacer(),Text('${t("mode")} $n',maxLines:1,style:const TextStyle(color:Colors.white70,fontSize:15,height:1.15)),SizedBox(height:32,width:double.infinity,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(t(key),maxLines:1,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600))))]))))),
 Positioned(top:-36,right:19,child:IgnorePointer(child:SizedBox(width:104,height:100,child:CustomPaint(painter:RadCardArt(n)))))]));
 Widget roundAction(IconData icon,VoidCallback onTap)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(30),child:Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0xffededed))),child:Icon(icon,color:const Color(0xff00b7df),size:19)));
 Widget avatar(int index,double size)=>ClipOval(child:SizedBox(width:size,height:size,child:Stack(clipBehavior:Clip.hardEdge,children:[Positioned(left:-(index%4)*size,top:-(index~/4)*size,width:size*4,height:size*2,child:Image.asset('assets/images/radquiz_reference_avatars.jpg',fit:BoxFit.fill,filterQuality:FilterQuality.high))])));
 Widget rank(BuildContext c){
 final now=DateTime.now();final filtered=scores.where((s){final d=DateTime.tryParse(s['date'].toString());return d!=null&&(period==2||(period==0?d.year==now.year&&d.month==now.month&&d.day==now.day:now.difference(d).inDays<7));}).toList();
 final points=filtered.where((s)=>s['mode']=='duel').fold<int>(0,(a,s)=>a+(s['score'] as int)*100);
 final factor=[1,3,7][period];
 final sample=[('Sophia',2550*factor,1),('Dylan',2420*factor,0),('Austin',2110*factor,2),('Amelia',1970*factor,4),('Liliana',1965*factor,5),('Thomas',1840*factor,6),('Ariana',1802*factor,7)];
 final user=(t('you'),points,3);
 final standings=[...sample,user]..sort((a,b)=>b.$2.compareTo(a.$2));
 final userRank=standings.indexOf(user)+1;
 return ListView(padding:const EdgeInsets.fromLTRB(24,47,24,14),children:[
 Text(t('rank'),textAlign:TextAlign.center,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w600)),const SizedBox(height:15),
 Row(children:List.generate(3,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:InkWell(onTap:()=>setState(()=>period=i),borderRadius:BorderRadius.circular(24),child:Container(height:35,alignment:Alignment.center,decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),gradient:period==i?const LinearGradient(colors:[Color(0xfff56d90),Color(0xffff7eae)]):null,border:Border.all(color:period==i?Colors.transparent:const Color(0xffeeeeee),width:1.6)),child:Text(t(['today','week','all'][i]),maxLines:1,style:TextStyle(fontSize:12,fontWeight:FontWeight.w500,color:period==i?Colors.white:Colors.black)))))))),
 const SizedBox(height:22),
 Row(crossAxisAlignment:CrossAxisAlignment.center,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[podium(2,standings[1],const Color(0xffaaaab0),67),podium(1,standings[0],const Color(0xfff0b900),108),podium(3,standings[2],const Color(0xffad8650),67)]),
 const SizedBox(height:22),
 rankRow(userRank,user,true),
 const SizedBox(height:9),
 ...standings.asMap().entries.where((e)=>e.key>=3&&e.value!=user).map((e)=>Padding(padding:const EdgeInsets.only(bottom:10),child:rankRow(e.key+1,e.value,false))),
 primaryAction(t('online'),()=>openOnline(c),Icons.people_alt_outlined),const SizedBox(height:8),Text(['Practice ranking • sample classmates','Classifica di prova • compagni di esempio','Clasificación de práctica • ejemplos','Classement de pratique • exemples','Übungsrangliste • Beispielprofile'][langs.keys.toList().indexOf(lang)],textAlign:TextAlign.center,style:const TextStyle(color:Colors.grey,fontSize:10)),
 ]);
 }
 Widget rankRow(int n,(String,int,int) entry,bool isYou)=>Container(height:68,padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(color:isYou?Colors.white:mint,borderRadius:BorderRadius.circular(19),border:isYou?Border.all(color:const Color(0xffededed),width:2):null),child:Row(children:[SizedBox(width:23,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('$n',style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600)),Icon(n.isEven?Icons.arrow_drop_down:Icons.arrow_drop_up,color:n.isEven?const Color(0xffee8e72):const Color(0xffedc413),size:21)])),const SizedBox(width:9),avatar(entry.$3,46),const SizedBox(width:12),Expanded(child:Text(entry.$1,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w500))),Container(width:66,height:26,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xffdce7fa),borderRadius:BorderRadius.circular(20)),child:Text('${entry.$2}',style:const TextStyle(fontSize:12)))]));
 Widget podium(int n,(String,int,int) entry,Color color,double size)=>Column(mainAxisSize:MainAxisSize.min,children:[
 if(n==1)const SizedBox(width:32,height:30,child:CustomPaint(painter:RankCrown()))else const SizedBox(height:30),
 Stack(alignment:Alignment.bottomCenter,clipBehavior:Clip.none,children:[Container(width:size+8,height:size+8,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:color,width:3)),child:avatar(entry.$3,size)),Positioned(bottom:-11,child:Container(width:31,height:31,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[color.withValues(alpha:.66),color])),child:Text('$n',style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600))))]),
 const SizedBox(height:18),Text(entry.$1,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))]);
 Widget profile(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('profile'),Icons.person_outline),
 panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(t('language')),leading:const Icon(Icons.language,color:blue),trailing:DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,style:const TextStyle(fontSize:13)))).toList(),onChanged:(v){if(v!=null)saveLocale(v);})),
 const Divider(),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.logout,color:blue),title:Text(t('logout')),onTap:()=>setState((){signed=false;tab=2;}))]),
 const SizedBox(height:16),primaryAction(t('stats'),()=>openStats(c),Icons.bar_chart_rounded),
 const SizedBox(height:12),primaryAction(t('cloud'),()=>openOnline(c),Icons.cloud_outlined),
 const SizedBox(height:24),Text(t('history'),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w600,color:blue)),
 if(scores.isEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(t('empty'),style:const TextStyle(color:Colors.grey))),
 ...scores.reversed.take(30).map((v)=>Padding(padding:const EdgeInsets.only(top:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.fact_check_outlined,color:blue),title:Text(t(v['mode']?.toString()??'review')),subtitle:Text(v['date'].toString().split('T').first),trailing:Text('${v['score']}/${v['total']}',style:const TextStyle(fontWeight:FontWeight.bold)))])))
 ]);
 Widget packs(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('packs'),Icons.library_books_outlined),
 gradientPanel([Text('${questions.length}',style:const TextStyle(fontSize:38,fontWeight:FontWeight.bold,color:Colors.white)),Text(t('questions'),style:const TextStyle(color:Colors.white70,fontSize:15))]),
 const SizedBox(height:22),primaryAction(t('import')+' (JSON / XLSX)',()=>importPack(c),Icons.upload_file),
 const SizedBox(height:12),primaryAction(t('create'),()=>createQuestion(c),Icons.add_circle_outline),
 const SizedBox(height:20),...questions.take(100).map((q)=>Padding(padding:const EdgeInsets.only(bottom:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(q.question),trailing:IconButton(tooltip:t(isSaved(q)?'unsave':'save'),onPressed:()=>toggleSave(q),icon:Icon(isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900))))])))
 ]);
 Widget statistics(BuildContext c,StateSetter refresh){
 final active=questions.map((q)=>recall[q.bookmarkKey]).whereType<Recall>().toList();
 final attempts=active.fold<int>(0,(n,v)=>n+v.attempts),errors=active.fold<int>(0,(n,v)=>n+v.errors);
 final pct=attempts==0?0:((attempts-errors)*100/attempts).round();
 final categories=['new','learning','developing','consolidating','retained'];
 final topics=questions.map((q)=>q.category).toSet().toList();
 return ListView(padding:const EdgeInsets.fromLTRB(24,18,24,24),children:[
 gradientPanel([Text(t('accuracy'),style:const TextStyle(color:Colors.white70)),Text('$pct%',style:const TextStyle(color:Colors.white,fontSize:42,fontWeight:FontWeight.bold)),Text('$attempts ${t('attempts')} • $errors ${t('errors')}',style:const TextStyle(color:Colors.white))]),
 const SizedBox(height:22),Text(t('smart'),style:const TextStyle(color:blue,fontSize:23,fontWeight:FontWeight.w600)),
 const SizedBox(height:12),primaryAction('${t('due')} • ${dueQuestions.length}',dueQuestions.isEmpty?null:()async{await start(c,false,subset:dueQuestions);if(c.mounted)refresh((){});},Icons.schedule),
 const SizedBox(height:10),primaryAction('${t('weak')} • ${missedQuestions.length}',missedQuestions.isEmpty?null:()async{await start(c,false,subset:missedQuestions);if(c.mounted)refresh((){});},Icons.refresh),
 const SizedBox(height:20),
 for(int i=0;i<categories.length;i++)Padding(padding:const EdgeInsets.only(bottom:10),child:panel([Row(children:[Icon(Icons.circle,size:13,color:[Colors.grey,Colors.red,Color(0xffe6c500),blue,Colors.green][i]),const SizedBox(width:10),Expanded(child:Text(t(categories[i]))),Text('${i==0?questions.length-active.length:active.where((v)=>v.category==categories[i]).length}',style:const TextStyle(fontWeight:FontWeight.bold))])])),
 const SizedBox(height:14),Text(t('categoryStats'),style:const TextStyle(color:blue,fontSize:21,fontWeight:FontWeight.w600)),for(final topic in topics)Padding(padding:const EdgeInsets.only(top:10),child:panel([Text(topic,style:const TextStyle(fontWeight:FontWeight.w600)),Builder(builder:(_){final rows=questions.where((q)=>q.category==topic).map((q)=>recall[q.bookmarkKey]).whereType<Recall>();final n=rows.fold<int>(0,(a,v)=>a+v.attempts),e=rows.fold<int>(0,(a,v)=>a+v.errors);return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(n==0?'—':'${((n-e)*100/n).round()}% • $n ${t('attempts')}'),const SizedBox(height:5),LinearProgressIndicator(value:n==0?0:(n-e)/n,color:blue,backgroundColor:const Color(0xffe7efff))]);})])),
 const SizedBox(height:14),Text(t('weak'),style:const TextStyle(color:blue,fontSize:21,fontWeight:FontWeight.w600)),
 for(final q in missedQuestions.take(20))Padding(padding:const EdgeInsets.only(top:10),child:panel([Text(q.question,style:const TextStyle(fontWeight:FontWeight.w600)),Text('${recall[q.bookmarkKey]?.errors??0} ${t('errors')} / ${recall[q.bookmarkKey]?.attempts??0} ${t('attempts')}',style:const TextStyle(color:blue)),if(recall[q.bookmarkKey]!=null)Text('${t(recall[q.bookmarkKey]!.category)} • ${t('due')}: ${recall[q.bookmarkKey]!.due.toLocal().toString().substring(0,16)}',style:const TextStyle(color:Colors.grey,fontSize:12))]))
 ]);
 }
 Widget favorites(BuildContext c){
 final list=libraryTab==0?bookmarks:missedQuestions;
 return ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('library'),Icons.bookmark_outline),
 if(dueQuestions.isNotEmpty)...[primaryAction('${t('smart')} • ${dueQuestions.length}',()=>start(c,false,subset:dueQuestions),Icons.auto_awesome),const SizedBox(height:16)],
 Row(children:List.generate(2,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(label:Text(t(i==0?'library':'mistakes'),style:TextStyle(fontSize:12,color:libraryTab==i?Colors.white:Colors.black)),selected:libraryTab==i,selectedColor:blue,showCheckmark:false,onSelected:(_)=>setState(()=>libraryTab=i)))))),
 const SizedBox(height:20),
 if(list.isEmpty)panel([const Icon(Icons.bookmark_border,size:40,color:blue),const SizedBox(height:10),Text(t(libraryTab==0?'nosaved':'none'),textAlign:TextAlign.center)])
 else ...list.map((q)=>Padding(padding:const EdgeInsets.only(bottom:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(q.question),subtitle:Text(libraryTab==0?q.options[q.answer]:'${recall[q.bookmarkKey]?.errors??0} ${t('errors')} • ${t(recall[q.bookmarkKey]?.category??'learning')}'),trailing:IconButton(tooltip:t(isSaved(q)?'unsave':'save'),onPressed:()=>toggleSave(q),icon:Icon(isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900))))]))),
 if(list.isNotEmpty)primaryAction(t('practice'),()=>start(c,false,subset:List.of(list)),Icons.play_arrow_rounded)
 ]);
 }
}
Widget pageTitle(String title,IconData icon)=>Padding(padding:const EdgeInsets.only(bottom:22),child:Row(children:[Expanded(child:Text(title,style:const TextStyle(color:blue,fontSize:27,fontWeight:FontWeight.w600))),Icon(icon,color:blue,size:30)]));
Widget panel(List<Widget> children)=>Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffdce8ff)),borderRadius:BorderRadius.circular(20),boxShadow:const [BoxShadow(color:Color(0x0d2757a5),blurRadius:10,offset:Offset(0,3))]),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children));
Widget gradientPanel(List<Widget> children)=>Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[blue,Color(0xff00bdeb)]),borderRadius:BorderRadius.circular(23),boxShadow:const [BoxShadow(color:Color(0x25000000),blurRadius:12,offset:Offset(0,5))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children));
Widget primaryAction(String label,VoidCallback? action,IconData icon)=>SizedBox(height:53,width:double.infinity,child:FilledButton.icon(onPressed:action,style:FilledButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),icon:Icon(icon),label:Text(label,textAlign:TextAlign.center)));
class QuizConfig{
 final int count;final int? seconds;
 const QuizConfig(this.count,this.seconds);
}
class SetupScreen extends StatefulWidget{
 final String mode;final int available;final String Function(String) t;final VoidCallback? onOnline;
 const SetupScreen({super.key,required this.mode,required this.available,required this.t,this.onOnline});
 @override State<SetupScreen> createState()=>_SetupScreenState();
}
class _SetupScreenState extends State<SetupScreen>{
 late bool timed;late int count;int seconds=60;
 String t(String k)=>widget.t(k);
 @override void initState(){super.initState();timed=widget.mode=='duel';count=widget.available<10?widget.available:10;}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('setup'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t(widget.mode),Icons.tune),gradientPanel([Text(t(widget.mode+'desc'),style:const TextStyle(color:Colors.white,fontSize:16,height:1.5))]),
 const SizedBox(height:22),panel([Text(t('count'),style:const TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
 Row(children:[IconButton(onPressed:count>1?()=>setState(()=>count--):null,icon:const Icon(Icons.remove_circle_outline)),Expanded(child:Text('$count / ${widget.available}',textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold))),IconButton(onPressed:count<widget.available?()=>setState(()=>count++):null,icon:const Icon(Icons.add_circle_outline))]),
 TextButton(onPressed:()=>setState(()=>count=widget.available),child:Text(t('allquestions')))]),
 const SizedBox(height:16),panel([SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(t('timed')),value:timed,onChanged:widget.mode=='duel'?null:(v)=>setState(()=>timed=v)),
 if(timed)...[Text(t('perquestion'),style:const TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:10),
 Row(children:[IconButton(tooltip:'-5 s',onPressed:seconds>5?()=>setState(()=>seconds-=5):null,icon:const Icon(Icons.remove_circle_outline,color:blue)),Expanded(child:Text('$seconds sec',key:const ValueKey('configured-seconds'),textAlign:TextAlign.center,style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold,color:blue))),IconButton(tooltip:'+5 s',onPressed:seconds<300?()=>setState(()=>seconds+=5):null,icon:const Icon(Icons.add_circle_outline,color:blue))]),
 Wrap(spacing:6,runSpacing:4,children:[for(final v in [5,10,15,30,60,90,120,180,300])ChoiceChip(label:Text('${v}s'),selected:v==seconds,showCheckmark:false,selectedColor:blue,labelStyle:TextStyle(color:v==seconds?Colors.white:Colors.black),onSelected:(_)=>setState(()=>seconds=v))])]]),
 
 const SizedBox(height:22),primaryAction(t('practice'),()=>Navigator.pop(context,QuizConfig(count,timed?seconds:null)),Icons.play_arrow_rounded),if(widget.onOnline!=null)...[const SizedBox(height:12),primaryAction(t('online'),widget.onOnline,Icons.people_alt_outlined)]
 ])));
}
class QuestionEditor extends StatefulWidget{
 final String Function(String) t;const QuestionEditor({super.key,required this.t});
 @override State<QuestionEditor> createState()=>_QuestionEditorState();
}
class _QuestionEditorState extends State<QuestionEditor>{
 final fields=List.generate(6,(_)=>TextEditingController());int correct=0;String? error;
 String t(String k)=>widget.t(k);
 @override void dispose(){for(final f in fields){f.dispose();}super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('create'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t('create'),Icons.edit_note),
 for(int i=0;i<6;i++)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(key:ValueKey('editor-field-$i'),controller:fields[i],maxLines:i==0||i==5?3:1,decoration:InputDecoration(labelText:i==0?t('question'):i==5?t('explanation'):'${t('option')} ${['A','B','C','D'][i-1]}',filled:true,fillColor:const Color(0xfff0f5ff),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))),
 Text(t('correct'),style:const TextStyle(fontWeight:FontWeight.w600)),Wrap(spacing:8,children:List.generate(4,(i)=>ChoiceChip(label:Text(['A','B','C','D'][i]),selected:correct==i,onSelected:(_)=>setState(()=>correct=i)))),
 if(error!=null)Text(error!,style:const TextStyle(color:Colors.red)),
 const SizedBox(height:16),primaryAction(t('add'),(){final v=fields.map((f)=>f.text.trim()).toList();if(v.take(5).any((x)=>x.isEmpty)||v.sublist(1,5).toSet().length!=4){setState(()=>error=t('invalid'));return;}Navigator.pop(context,Q('local_${DateTime.now().microsecondsSinceEpoch}',v[0],v.sublist(1,5),correct,v[5]));},Icons.add)
 ])));
}
class QuizScreen extends StatefulWidget{
 final List<Q> qs;final bool exam,competitive;final int? seconds;final String Function(String) t;
 final bool Function(Q) isSaved;final Future<void> Function(Q) toggleSave;
 final Future<void> Function(int,List<Q>,int) onComplete;
 const QuizScreen({super.key,required this.qs,required this.exam,required this.competitive,required this.seconds,required this.t,required this.isSaved,required this.toggleSave,required this.onComplete});
 @override State<QuizScreen> createState()=>_QuizScreenState();
}
class _QuizScreenState extends State<QuizScreen>{
 int index=0,player=0,remaining=0;bool finished=false,handoff=false,locked=false,timedOut=false,committed=false;
 final answers=[<int,int>{},<int,int>{}];final elapsed=[0,0];Timer? timer;final clock=Stopwatch();
 String t(String k)=>widget.t(k);
 bool get reveal=>!widget.exam&&!widget.competitive;
 String get mode=>widget.competitive?'duel':widget.exam?'exam':'review';
 int score(int p)=>answers[p].entries.where((e)=>widget.qs[e.key].answer==e.value).length;
 @override void initState(){super.initState();beginQuestion();}
 @override void dispose(){timer?.cancel();clock.stop();super.dispose();}
 void beginQuestion(){
 timer?.cancel();remaining=widget.seconds??0;locked=false;timedOut=false;clock..reset()..start();
 if(widget.seconds!=null)timer=Timer.periodic(const Duration(seconds:1),(_){
 if(!mounted||locked||finished||handoff)return;
 final next=(widget.seconds!-clock.elapsed.inSeconds).clamp(0,remaining-1).toInt();
 if(next<=0){setState((){remaining=0;timedOut=true;lock();});if(!reveal)advance();}else{setState(()=>remaining=next);}
 });
 }
 void lock(){if(locked)return;timer?.cancel();clock.stop();final ms=widget.seconds==null?clock.elapsedMilliseconds:clock.elapsedMilliseconds.clamp(0,widget.seconds!*1000).toInt();elapsed[player]+=timedOut?(widget.seconds??0)*1000:ms;locked=true;}
 void choose(int i){if(locked)return;setState((){answers[player][index]=i;if(reveal||widget.competitive)lock();});}
 void advance(){
 if(finished||handoff)return;
 lock();
 if(index+1<widget.qs.length){setState((){index++;beginQuestion();});return;}
 if(widget.competitive&&player==0){setState(()=>handoff=true);return;}
 setState(()=>finished=true);
 if(!committed){committed=true;final missed=widget.qs.asMap().entries.where((e)=>answers[0][e.key]!=e.value.answer).map((e)=>e.value).toList();unawaited(widget.onComplete(score(0),missed,elapsed[0]));}
 }
 Future<void> bookmark(Q q)async{await widget.toggleSave(q);if(mounted)setState((){});}
 @override Widget build(BuildContext context){
 final q=widget.qs[index];final selected=answers[player][index];final white=finished||handoff;
 return Scaffold(backgroundColor:white?Colors.white:const Color(0xff5366de),
 bottomNavigationBar:finished?SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(24,8,24,12),child:primaryAction(t('back'),()=>Navigator.pop(context),Icons.home_outlined))):null,
 appBar:AppBar(titleTextStyle:TextStyle(fontFamily:'Poppins',fontWeight:FontWeight.w600,fontSize:19,color:white?blue:Colors.white),backgroundColor:white?Colors.white:const Color(0xff388fe8),foregroundColor:white?blue:Colors.white,title:Text(t(finished?'results':mode)),actions:[if(!white)IconButton(tooltip:t(widget.isSaved(q)?'unsave':'save'),onPressed:()=>bookmark(q),icon:Icon(widget.isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:widget.isSaved(q)?const Color(0xffffe337):Colors.white))]),
 body:DecoratedBox(decoration:BoxDecoration(gradient:white?null:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff388fe8),Color(0xff5863d8)])),child:SafeArea(child:handoff?ListView(padding:const EdgeInsets.all(24),children:[
 const SizedBox(height:65),const Icon(Icons.people_alt_rounded,size:90,color:blue),const SizedBox(height:24),Text(t('handoff'),textAlign:TextAlign.center,style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold,color:blue)),const SizedBox(height:24),primaryAction(t('ready'),()=>setState((){player=1;index=0;handoff=false;beginQuestion();}),Icons.play_arrow_rounded)
 ]):finished?results(context):ListView(padding:const EdgeInsets.all(24),children:[
 Row(children:[Expanded(child:Text('${index+1} / ${widget.qs.length}${widget.competitive?' • '+t(player==0?'player1':'player2'):''}',style:const TextStyle(color:Colors.white70,fontSize:14))),if(widget.seconds!=null)Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),decoration:BoxDecoration(color:remaining<=5?const Color(0xffe05258):Colors.white24,borderRadius:BorderRadius.circular(20)),child:Row(children:[const Icon(Icons.timer_outlined,color:Colors.white,size:18),const SizedBox(width:5),Text('${remaining}s',key:const ValueKey('countdown'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600))]))]),
 const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:(index+1)/widget.qs.length,color:Colors.white,backgroundColor:Colors.white24,minHeight:5)),
 const SizedBox(height:24),Text(q.question,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600)),const SizedBox(height:28),
 for(int i=0;i<4;i++)Padding(padding:const EdgeInsets.only(bottom:13),child:OutlinedButton(onPressed:locked?null:()=>choose(i),style:OutlinedButton.styleFrom(backgroundColor:optionColor(i,q,selected),disabledBackgroundColor:optionColor(i,q,selected),foregroundColor:blue,disabledForegroundColor:blue,side:BorderSide.none,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),padding:const EdgeInsets.symmetric(horizontal:16,vertical:20)),child:Row(children:[Expanded(child:Text(q.options[i],textAlign:TextAlign.center,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))),if(reveal&&locked&&i==q.answer)const Icon(Icons.check_circle,color:Colors.white)]))),
 if(timedOut)Text(t('timeout'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
 if(reveal&&locked)Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.17),borderRadius:BorderRadius.circular(16)),child:Text(q.explanation,style:const TextStyle(color:Colors.white,height:1.5))),
 const SizedBox(height:20),
 SizedBox(height:51,child:FilledButton(onPressed:(selected!=null||locked)?advance:null,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:blue,disabledBackgroundColor:Colors.white38,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),child:Text(t(index==widget.qs.length-1?'finish':'next')))),
 if(!locked&&!widget.competitive)TextButton(onPressed:advance,child:Text(t('skip'),style:const TextStyle(color:Colors.white)))
 ]))));
 }
 Color optionColor(int i,Q q,int? selected){if(reveal&&locked&&i==q.answer)return const Color(0xffe6e72c);if(selected==i)return reveal&&locked?const Color(0xffffb6bc):const Color(0xffc9e6ff);return Colors.white;}
 Widget results(BuildContext context){
 final a=score(0),b=score(1);
 final win=a==b?(elapsed[0]==elapsed[1]?-1:elapsed[0]<elapsed[1]?0:1):a>b?0:1;
 return ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t('results'),Icons.emoji_events_outlined),
 gradientPanel([Row(children:[const Icon(Icons.emoji_events_rounded,color:Color(0xffffe337),size:58),const SizedBox(width:16),Expanded(child:Text(widget.competitive?(win<0?t('tie'):'${t('winner')}: ${t(win==0?'player1':'player2')}'):'${t('score')}: $a / ${widget.qs.length}',style:const TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)))]),const SizedBox(height:14),ClipRRect(borderRadius:BorderRadius.circular(9),child:LinearProgressIndicator(value:a/widget.qs.length,minHeight:8,color:Colors.white,backgroundColor:Colors.white24)),const SizedBox(height:10),Text('${t('accuracy')}: ${(a*100/widget.qs.length).round()}%',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),
 if(widget.competitive)for(int p=0;p<2;p++)Text('${t(p==0?'player1':'player2')}: ${score(p)} / ${widget.qs.length} • ${(elapsed[p]/1000).toStringAsFixed(1)} s',style:const TextStyle(color:Colors.white,fontSize:16))]),
 const SizedBox(height:22),
 ...widget.qs.asMap().entries.map((e)=>Padding(padding:const EdgeInsets.only(bottom:12),child:panel([
 Row(children:[Icon(answers[0][e.key]==e.value.answer?Icons.check_circle:Icons.cancel,color:answers[0][e.key]==e.value.answer?const Color(0xff16835a):const Color(0xffd84c53)),const SizedBox(width:10),Expanded(child:Text(e.value.question,style:const TextStyle(fontWeight:FontWeight.w600))),IconButton(tooltip:t(widget.isSaved(e.value)?'unsave':'save'),onPressed:()=>bookmark(e.value),icon:Icon(widget.isSaved(e.value)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900)))]),
 Text('${t('youranswer')}: ${answers[0][e.key]==null?t('unanswered'):e.value.options[answers[0][e.key]!]}'),if(widget.competitive)Text('${t('player2')}: ${answers[1][e.key]==null?t('unanswered'):e.value.options[answers[1][e.key]!]}'),
 Text('${t('correct')}: ${e.value.options[e.value.answer]}',style:const TextStyle(color:Color(0xff16835a),fontWeight:FontWeight.w600)),
 if(e.value.explanation.isNotEmpty)Text(e.value.explanation)
 ]))),
 const SizedBox(height:8)
 ]);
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
   canvas.save();canvas.translate(42,44);canvas.rotate(-.11);
   box(const Rect.fromLTWH(-35,-5,70,30),const Color(0xff1a94cb),const Color(0xff27467c),5);
   box(const Rect.fromLTWH(-31,-1,62,20),const Color(0xfffff8dd),const Color(0xffd8cbb5),3);
   final left=Path()..moveTo(0,-25)..quadraticBezierTo(-19,-35,-32,-25)..lineTo(-32,7)..quadraticBezierTo(-15,0,0,13)..close();
   final right=Path()..moveTo(0,-25)..quadraticBezierTo(19,-35,32,-25)..lineTo(32,7)..quadraticBezierTo(15,0,0,13)..close();
   canvas.drawPath(left,Paint()..shader=const LinearGradient(colors:[Color(0xffffffff),Color(0xffeadac1)]).createShader(const Rect.fromLTWH(-32,-32,32,45)));
   canvas.drawPath(right,Paint()..color=const Color(0xfffff9e9));
   for(int i=0;i<4;i++){final y=-18+i*6.0;canvas.drawLine(Offset(-26,y),Offset(-6,y+3),Paint()..color=const Color(0xff9ca7b8)..strokeWidth=1.5);}
   box(const Rect.fromLTWH(5,-23,22,25),const Color(0xff4a77a8),const Color(0xff172d50),2);
   final bone=Paint()..color=const Color(0xffe4f7ff)..strokeWidth=2..strokeCap=StrokeCap.round;
   canvas.drawLine(const Offset(16,-19),const Offset(16,-3),bone);
   for(int i=0;i<3;i++){final y=-17+i*5.0;canvas.drawLine(Offset(10,y),Offset(22,y),bone);}
   canvas.restore();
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

class GoogleMark extends CustomPainter {
 const GoogleMark();
 @override void paint(Canvas canvas, Size size){
 final c=Offset(size.width/2,size.height/2),r=size.width*.30;
 final rect=Rect.fromCircle(center:c,radius:r);
 final p=Paint()..style=PaintingStyle.stroke..strokeWidth=size.width*.16..strokeCap=StrokeCap.butt;
 const colors=[Color(0xff4285f4),Color(0xff34a853),Color(0xfffbbc05),Color(0xffea4335)];
 const starts=[-.1,.77,2.38,3.55], sweeps=[.9,1.63,1.2,2.02];
 for(int i=0;i<4;i++){p.color=colors[i];canvas.drawArc(rect,starts[i],sweeps[i],false,p);}
 p.color=colors[0];canvas.drawLine(c,Offset(c.dx+r,c.dy),p);
 }
 @override bool shouldRepaint(covariant GoogleMark oldDelegate)=>false;
}

class RankCrown extends CustomPainter {
 const RankCrown();
 @override void paint(Canvas canvas, Size size){
 final w=size.width,h=size.height;
 final path=Path()..moveTo(w*.1,h*.28)..lineTo(w*.34,h*.51)..lineTo(w*.5,h*.12)..lineTo(w*.67,h*.51)..lineTo(w*.9,h*.28)..lineTo(w*.78,h*.78)..lineTo(w*.22,h*.78)..close();
 canvas.drawPath(path,Paint()..color=const Color(0xffa5ca41));
 canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.22,h*.82,w*.56,h*.08),const Radius.circular(2)),Paint()..color=const Color(0xff87a92f));
 }
 @override bool shouldRepaint(covariant RankCrown oldDelegate)=>false;
}

class Recall {
 final int attempts,errors,stage;final DateTime due;
 const Recall(this.attempts,this.errors,this.stage,this.due);
 factory Recall.fresh(DateTime now)=>Recall(0,0,0,now);
 factory Recall.fromJson(Map<String,dynamic> v)=>Recall(v['attempts'] as int,v['errors'] as int,v['stage'] as int,DateTime.parse(v['due'] as String));
 Map<String,dynamic> toJson()=>{'attempts':attempts,'errors':errors,'stage':stage,'due':due.toIso8601String()};
 String get category=>stage==0?'learning':stage==1?'developing':stage<=3?'consolidating':'retained';
 Recall record(bool correct,DateTime now){
 if(!correct)return Recall(attempts+1,errors+1,0,now.add(const Duration(minutes:10)));
 if(attempts>0&&now.isBefore(due))return Recall(attempts+1,errors,stage,due);
 final next=(stage+1).clamp(1,5).toInt();
 return Recall(attempts+1,errors,next,now.add(Duration(days:[0,1,3,7,14,30][next])));
 }
}
