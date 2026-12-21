import 'package:flutter/material.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_image.dart';
import '../../../core/theme/js_palette.dart';
Color get gpCream => JsPalette.canvas;
Color get gpInk => JsPalette.text;
Color get gpClay => JsPalette.primary;
Color get gpSoft => JsPalette.muted;
Color get gpLine => JsPalette.border;
Color get gpGreen => JsPalette.oliveTint;
void gpOpen(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
void gpNotice(BuildContext context, String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
/// Photo for [path]; when there is no photo, a sand-toned tile with [icon]
/// instead of an unrelated picture.
Widget gpPhoto(String? path,{double height=140,IconData icon=Icons.landscape_outlined}) {
  final placeholder=Container(height:height,width:double.infinity,decoration:BoxDecoration(gradient:LinearGradient(colors:[JsPalette.surfaceAlt,JsPalette.borderStrong],begin:Alignment.topLeft,end:Alignment.bottomRight)),alignment:Alignment.center,child:Icon(icon,color:Colors.white,size:height>100?52:30));
  if(path==null) return placeholder;
  return Image(image:jsImageProvider(path),height:height,width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>placeholder);
}
Widget gpTitle(String text,{double size=23}) => Text(text,style:TextStyle(fontFamily:'CormorantGaramond',fontWeight:FontWeight.bold,fontSize:size,color:gpInk));
Widget gpText(String text,{double size=12,Color? color,FontWeight weight=FontWeight.normal})=>Text(text,style:TextStyle(fontSize:size,color:color??gpInk,fontWeight:weight));
Widget gpChip(String text,{bool selected=false,VoidCallback? onTap})=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(24),child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),decoration:BoxDecoration(color:selected?gpInk:JsPalette.surface,borderRadius:BorderRadius.circular(24),border:Border.all(color:selected?gpInk:gpLine)),child:gpText(text,size:11,color:selected?JsPalette.onPrimary:gpInk)));
Widget gpButton(String label,VoidCallback onTap,{bool outline=false})=>SizedBox(width:double.infinity,height:44,child:ElevatedButton(onPressed:onTap,style:ElevatedButton.styleFrom(backgroundColor:outline?JsPalette.surface:gpInk,foregroundColor:outline?gpInk:JsPalette.onPrimary,side:outline?BorderSide(color:gpLine):null,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),elevation:0),child:Text(label,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))));
class GpPage extends StatelessWidget {
 final String title;final List<Widget> children;final Widget? bottom;final bool back;
 const GpPage({super.key,required this.title,required this.children,this.bottom,this.back=true});
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:gpCream,appBar:AppBar(backgroundColor:gpCream,centerTitle:true,elevation:0,automaticallyImplyLeading:false,leading:back&&Navigator.of(context).canPop()?const Center(child:JsBackButton()):null,leadingWidth:64,title:Text(title,style:TextStyle(fontSize:12,color:gpInk)),toolbarHeight:52),body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,24),children:children)),bottomNavigationBar:bottom==null?null:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(18,10,18,12),child:bottom!)));
}
class GpReviewCard extends StatelessWidget {final String name,comment;const GpReviewCard({super.key,required this.name,required this.comment});@override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:JsPalette.surface,border:Border.all(color:gpLine),borderRadius:BorderRadius.circular(13)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[CircleAvatar(radius:16,backgroundColor:gpLine,child:Text(context.tr('SK', 'س ك'),style:TextStyle(color:gpClay,fontSize:10))),const SizedBox(width:9),Expanded(child:gpText(name,weight:FontWeight.bold)),gpText(context.tr('Oct 2026', 'أكتوبر 2026'),size:10,color:gpSoft)]),const SizedBox(height:8),gpText('★ 5.0',color:gpClay),const SizedBox(height:6),gpText(comment)]));}

/// Honest notice shown above demo guide listings: these are sample profiles,
/// not real people, plus how a traveller can verify a licensed guide today.
class DemoGuidesNotice extends StatelessWidget {
  const DemoGuidesNotice({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: JsPalette.surface,
          border: Border.all(color: gpLine),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          gpText(context.tr('Demo guides', 'مرشدون تجريبيون'), weight: FontWeight.bold),
          const SizedBox(height: 4),
          gpText(
            context.tr(
                'These are sample profiles for the prototype, not real guides; ratings are placeholders. '
                'Before hiring any guide in Jordan, ask to see their Ministry of Tourism & Antiquities guide licence card, '
                'or ask the Jordan Tour Guides Association or your hotel to confirm it.',
                'هذه ملفات تجريبية للنموذج الأولي وليست لمرشدين حقيقيين، والتقييمات افتراضية. '
                'قبل التعاقد مع أي مرشد في الأردن، اطلب رؤية بطاقة ترخيص الإرشاد الصادرة عن وزارة السياحة والآثار، '
                'أو تأكّد منها عبر جمعية الأدلاء السياحيين الأردنية أو فندقك.'),
            size: 11,
            color: gpSoft,
          ),
        ]),
      );
}
