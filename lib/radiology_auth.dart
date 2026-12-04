import 'package:flutter/material.dart';
import 'radiology_theme.dart';
class RadiologyAuthLanding extends StatelessWidget {
 final String Function(String) t;final ValueChanged<String> onProvider;final VoidCallback onAlternative;final bool online;
 const RadiologyAuthLanding({super.key,required this.t,required this.onProvider,required this.onAlternative,this.online=false});
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:LayoutBuilder(builder:(c,b){
 return SingleChildScrollView(child:ConstrainedBox(constraints:BoxConstraints(minHeight:b.maxHeight),child:Padding(padding:const EdgeInsets.fromLTRB(26,22,26,22),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
 SizedBox(height:(b.maxHeight*.31).clamp(170.0,265.0).toDouble(),child:Center(child:Transform.rotate(angle:-.055,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[logoText('RADIOLOGY',43),logoText('TRIVIA',44)])))),
 const SizedBox(height:18),Text(t('continue'),style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w500)),const SizedBox(height:18),
 auth('apple',Icons.apple,Colors.black),auth('google',Icons.g_mobiledata,Colors.blue),auth('facebook',Icons.facebook,Colors.blue),
 const SizedBox(height:6),TextButton(onPressed:onAlternative,style:TextButton.styleFrom(minimumSize:const Size(0,48),padding:const EdgeInsets.symmetric(horizontal:10,vertical:10)),child:Text(online?'or sign in with email':t('phone'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w600))),
 const SizedBox(height:16),Text(online?'Online play requires a verified account.':t('terms'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffe5edff),fontSize:12)),
 ])))));
 })));
 Widget logoText(String label,double size)=>FittedBox(fit:BoxFit.scaleDown,child:Stack(alignment:Alignment.center,children:[
 for(int i=6;i>=1;i--)Transform.translate(offset:Offset(-i.toDouble()*.45,i.toDouble()*.9),child:Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=9..color=const Color(0xff124759)))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=7..color=const Color(0xff008da2),shadows:const [Shadow(color:Colors.black54,offset:Offset(-4,8),blurRadius:6)])),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xffffb966))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,color:Colors.white)),
 ]));
 Widget auth(String key,IconData icon,Color color)=>Padding(padding:const EdgeInsets.only(bottom:14),child:SizedBox(width:double.infinity,height:49,child:FilledButton(onPressed:()=>onProvider(key),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Row(children:[if(key=='google')const SizedBox(width:23,height:23,child:CustomPaint(painter:GoogleMark()))else Icon(icon,color:color,size:23),Expanded(child:Text(t(key),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16))),const SizedBox(width:23)]))));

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

