import 'dart:convert';
import 'package:flutter/material.dart';
class PortraitPainter extends CustomPainter{
 final int index;const PortraitPainter(this.index);
 @override void paint(Canvas canvas,Size size){canvas.save();canvas.scale(size.width/100,size.height/100);final p=Paint()..isAntiAlias=true;final backgrounds=[0xffe3d3f0,0xffd0e8fa,0xfff6dfc9,0xffdce9ff,0xfff0d7dc,0xffd8e9dc,0xffe5e0d1,0xffe0d9fa];final skins=[0xffb87951,0xffe3ad8b,0xffd29870,0xffcba380,0xffa76c47,0xffe9b995,0xff8a5639,0xffd29a78];final hair=[0xff252126,0xff4b2d26,0xff252b35,0xff53657b,0xff38261d,0xff875332,0xff231b1c,0xff3d3027];final shirts=[0xff4872ca,0xff9b658f,0xff5a7f75,0xff5264df,0xffb86273,0xff557ca3,0xff385562,0xff8b72bb];final i=index%8;
 p.color=Color(backgrounds[i]);canvas.drawRect(const Rect.fromLTWH(0,0,100,100),p);if(i==3){p.color=const Color(0xff6c84c2);canvas.drawCircle(const Offset(50,36),17,p);canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20,59,60,48),const Radius.circular(26)),p);canvas.restore();return;}
 p.color=Color(hair[i]);canvas.drawOval(Rect.fromCenter(center:const Offset(50,38),width:54,height:i.isOdd?72:58),p);
 p.color=Color(shirts[i]);canvas.drawOval(const Rect.fromLTWH(9,65,82,62),p);p.color=Color(skins[i]);canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40,54,20,20),const Radius.circular(6)),p);canvas.drawOval(const Rect.fromLTWH(29,20,42,49),p);canvas.drawOval(const Rect.fromLTWH(24,38,10,14),p);canvas.drawOval(const Rect.fromLTWH(66,38,10,14),p);
 p.color=Color(hair[i]);final top=Path()..moveTo(27,39)..quadraticBezierTo(19,5,50,9)..quadraticBezierTo(82,9,73,43)..quadraticBezierTo(65,20,48,25)..quadraticBezierTo(36,34,27,39);canvas.drawPath(top,p);
 p.color=const Color(0xff39313a);canvas.drawCircle(const Offset(40,42),2.1,p);canvas.drawCircle(const Offset(60,42),2.1,p);p.style=PaintingStyle.stroke;p.strokeWidth=1.6;p.strokeCap=StrokeCap.round;canvas.drawLine(const Offset(37,36),const Offset(44,35),p);canvas.drawLine(const Offset(56,35),const Offset(63,36),p);p.color=const Color(0xffa36056);canvas.drawArc(const Rect.fromLTWH(44,48,12,10),0.15,2.85,false,p);p.style=PaintingStyle.fill;canvas.restore();}
 @override bool shouldRepaint(covariant PortraitPainter old)=>old.index!=index;
}


class RadAvatar extends StatelessWidget{
 final String identity;final bool self;final double size;final int? sampleIndex;final String? photo;
 const RadAvatar({super.key,required this.identity,this.self=false,this.size=54,this.sampleIndex,this.photo});
 @override Widget build(BuildContext c){Widget fallback()=>ColoredBox(color:const Color(0xffdce7fa),child:Center(child:Icon(Icons.person,color:const Color(0xff6582b3),size:size*.58)));
 Widget child=fallback();if(photo!=null&&photo!.isNotEmpty){try{child=Image.memory(base64Decode(photo!),fit:BoxFit.cover,errorBuilder:(_,__,___)=>fallback());}catch(_){}}
 else if(sampleIndex!=null){child=Image.asset('assets/images/rad_sample_${sampleIndex!%8}.jpg',fit:BoxFit.cover,errorBuilder:(_,__,___)=>fallback());}
 return ClipOval(child:SizedBox(width:size,height:size,child:child));
 }
}
class RadTrophy extends StatelessWidget {
 final double size;
 const RadTrophy({super.key,this.size=72});
 @override Widget build(BuildContext context)=>Center(
  widthFactor:1,heightFactor:1,
  child:SizedBox.square(dimension:size,child:Image.asset(
   'assets/images/rad_trophy.webp',fit:BoxFit.contain,
   filterQuality:FilterQuality.high,semanticLabel:'Trophy',
  )),
 );
}
