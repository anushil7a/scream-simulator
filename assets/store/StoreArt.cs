using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
class StoreArt {
 static Graphics g;
 static string ink="100F29",w="FFFFFF",a,b,c;
 static Color col(string x){return ColorTranslator.FromHtml("#"+x);}
 static Brush fill(string s){return new SolidBrush(col(s));}
 static Pen pen(string s,float n){return new Pen(col(s),n){LineJoin=LineJoin.Round,StartCap=LineCap.Round,EndCap=LineCap.Round};}
 static PointF[] pts(float[] xy){var p=new PointF[xy.Length/2];for(int i=0;i<p.Length;i++)p[i]=new PointF(xy[i*2],xy[i*2+1]);return p;}
 static void P(string f,int edge,params float[] xy){var p=pts(xy);if(edge>0)g.DrawPolygon(pen(ink,edge*2),p);g.FillPolygon(fill(f),p);}
 static void L(string f,int n,params float[] xy){g.DrawLines(pen(f,n),pts(xy));}
 static void E(string f,int edge,float x,float y,float r,float h){if(edge>0)g.DrawEllipse(pen(ink,edge*2),x-r,y-h,2*r,2*h);g.FillEllipse(fill(f),x-r,y-h,2*r,2*h);}
 static void text(string s,float x,float y,float width,float h,string hi,string low,int edge) {
   var p=new GraphicsPath();p.AddString(s,new FontFamily("Arial"),(int)(FontStyle.Bold|FontStyle.Italic),140,new PointF(0,0),StringFormat.GenericTypographic);
   var r=p.GetBounds();float sx=width/r.Width,sy=h/r.Height;
   p.Transform(new Matrix(sx,0,0,sy,x-width/2-r.X*sx,y-h/2-r.Y*sy));
   var save=g.Save();g.TranslateTransform(0,9);g.DrawPath(pen(ink,edge*2+2),p);g.FillPath(fill(ink),p);g.Restore(save);
   g.DrawPath(pen(ink,edge*2),p);g.FillPath(new LinearGradientBrush(new PointF(0,y-h/2-2),new PointF(0,y+h/2+2),col(hi),col(low)),p);
 }
 static void star(float x,float y,float r){P(w,0,x,y-r,x+r*.21f,y-r*.2f,x+r*.76f,y,x+r*.21f,y+r*.2f,x,y+r,x-r*.21f,y+r*.2f,x-r*.76f,y,x-r*.21f,y-r*.2f);}
 static void baseArt(int seed){
  var rand=new Random(180+seed);
  var path=new GraphicsPath();path.AddEllipse(-112,-112,736,736);
  var brush=new PathGradientBrush(path){CenterColor=col(b),CenterPoint=new PointF(256,246),SurroundColors=new[]{col(ink)}};
  g.FillRectangle(brush,0,0,512,512);
  for(int i=0;i<36;i++){var s=g.Save();g.TranslateTransform(256,256);g.RotateTransform(10*i);g.FillPolygon(new SolidBrush(Color.FromArgb(i%2==0?36:50,col(i%2==0?a:ink))),pts(new float[]{0,rand.Next(42,183),-7,377,rand.Next(12,65),377}));g.Restore(s);}
  for(int i=0;i<3;i++)g.DrawEllipse(pen(c,i==0?4:2),64+i*12,64+i*12,384-i*24,384-i*24);
  for(int i=0;i<36;i++){var t=g.Save();g.TranslateTransform(256,256);g.RotateTransform(i*10);P(i%4==0?w:a,0,0,196,5,206,0,215,-5,206);g.Restore(t);}
  g.DrawEllipse(pen(ink,17),20,20,472,472);g.DrawEllipse(pen(a,9),20,20,472,472);
  for(int i=0;i<4;i++){g.DrawArc(pen(ink,22),29,29,454,454,15+90*i,60);g.DrawArc(pen(c,12),29,29,454,454,15+90*i,60);g.DrawArc(pen(a,6),26,26,460,460,15+90*i,34);g.DrawArc(pen(w,4),21,21,470,470,15+90*i,17);}
 }
 static void coin(float x,float y,float size){
  var s=g.Save();g.TranslateTransform(x,y);g.ScaleTransform(size,size);g.RotateTransform(16);
  E("C35610",10,0,12,76,71);E("FFDB38",7,0,0,76,71);E("FC9017",0,0,0,59,54);
  g.DrawArc(pen("FFF7AB",8),-68,-63,136,126,175,159);P("FFE759",3,0,-42,37,0,0,42,-37,0);P(w,0,0,-38,-3,0,-33,0);g.Restore(s);
 }
 static void bolt(){
  P("FFB10B",12,302,78,129,270,226,270,174,421,394,198,287,198,346,78);
  P("FFF476",0,302,78,129,270,251,239,174,421,348,216,259,230,346,78);P(w,0,302,78,148,259,229,208);
 }
 static void boost(bool xp){
  var r=g.Save();g.TranslateTransform(253,236);g.RotateTransform(16);
  P(b,13,-60,-98,-60,-152,60,-152,60,-98,49,-98,49,-65,118,13,118,90,72,135,-72,135,-118,90,-118,13,-49,-65,-49,-98);
  P(a,0,-60,-145,60,-145,60,-113,-60,-113);L(ink,13,-51,-97,51,-97);
  P(c,0,-42,-86,25,-86,25,-54,96,20,96,84,59,115,-60,115,-96,85,-96,21,-42,-55);
  P(a,0,-103,22,-42,35,32,-1,103,27,103,82,62,123,-61,123,-103,82);
  L(w,12,-24,-69,-24,-48,-76,12);L(w,8,-94,54,-94,74,-66,103);
  if(xp)text("XP",0,60,139,57,w,"96F5FF",7);else coin(0,61,.72f);
  g.Restore(r);text("2x",237,381,170,85,w,a,11);star(132,155,38);star(380,291,24);
 }
 static void sparkBurst(){
  P(a,10,257,60,293,186,391,119,336,221,447,243,341,288,384,381,278,324,228,437,205,321,94,374,161,268,60,222,182,203,146,107,239,176);
  P(w,0,257,112,273,216,368,155,310,241,391,252,301,275,349,340,261,297,231,384,230,284,134,338,197,254,110,234,222,226,182,149,250,211);
  P(b,0,259,180,295,242,265,304,218,247);P(ink,0,258,207,278,244,261,277,237,246);
  L(w,11,85,311,157,287);L(w,9,338,195,428,156);star(367,92,23);star(145,396,26);
 }
 static void premium(){
  var r=g.Save();g.TranslateTransform(256,256);g.RotateTransform(-32);
  for(int i=-1;i<=1;i+=2){
   g.ScaleTransform(1,i);
   P(i==1?"F444AC":"14D8FD",10,-178,7,-92,46,-136,76,-10,58,56,88,191,26,90,42,34,19,-41,30);
   P(w,0,-113,37,5,46,55,69,174,30,49,54,-9,31);g.ScaleTransform(1,i);
  }
  P("FFCB19",9,-193,-4,-92,-22,8,-13,-24,-46,196,0,17,26,48,9,-75,19);
  P(w,0,-186,-3,132,-3,83,-12,182,-1,-88,8);g.Restore(r);star(177,111,39);star(341,385,34);
 }
 static void spectrum(){
  string[] palette={"FF4058","FF9137","FFE645","69F474","19E4F3","6A73FF","F04FFF"};
  for(int i=0;i<7;i++){float yy=74+i*51;P(palette[i],3,268,238,382-Math.Abs(i-3)*19,yy,425-Math.Abs(i-3)*22,yy+45,269,271);}
  P("72E6FF",12,230,94,329,336,92,336);P("6356DD",0,229,149,306,320,125,320);P(w,0,230,94,216,158,121,319,92,336);
  P("35CBFF",0,219,181,173,297,240,275);P(w,0,50,234,214,247,270,228,221,275,65,272);star(219,254,69);star(251,381,32);
 }
 static void board(){
  P("24D9F5",6,58,277,275,181,307,275,134,421,175,341,77,387,145,283);
  P(w,0,89,276,230,226,112,342,206,274,173,267);
  P("009DD9",11,91,218,174,219,338,117,426,114,407,204,264,338,224,398,177,370,199,314,102,260);
  P("0D2449",0,91,218,182,226,340,126,426,114,369,182,224,362,186,348,210,300);
  P("4E7295",0,118,226,180,230,361,124,271,236,199,271);L("68FEFF",10,188,246,333,151,383,132);
  P("FFDD3F",0,305,214,335,193,251,290,260,258);L(w,8,216,305,232,321,392,161);
  L("FFE142",9,221,372,243,339);star(147,164,29);star(375,262,38);
 }
 static void crown(){
  P("E67912",12,85,164,185,224,256,101,330,224,427,164,372,324,140,324);
  P("FFE45B",0,85,164,200,253,256,101,321,254,427,164,366,297,146,297);
  P("FFFBB0",0,85,164,160,281,183,281);P(w,0,256,101,261,194,201,254);
  P("FDCA18",9,137,319,374,319,366,365,146,365);L("FFF6A7",9,152,334,361,334);
  P("F72965",8,256,190,296,246,256,303,216,246);P("FF9DAD",0,256,190,246,248,216,246);
  for(int i=-1;i<=1;i++)E("FFF292",6,256+i*158,95+Math.Abs(i)*64,19,19);
  star(345,124,35);star(163,353,33);
 }
 static void avatar(float x,float y,float scale,string color,bool run){
  var r=g.Save();g.TranslateTransform(x,y);g.ScaleTransform(scale,scale);
  if(run)g.RotateTransform(15);
  if(run){L(ink,50,-19,40,-50,90,-110,85);L(color,28,-19,40,-50,90,-110,85);
   L(ink,50,0,38,55,62,46,128);L(color,29,0,38,55,62,46,128);
   L(ink,48,2,-17,71,0,94,-45);L(color,27,2,-17,71,0,94,-45);
   L(ink,48,-25,-22,-84,-19,-107,18);L(color,26,-25,-22,-84,-19,-107,18);}
  else foreach(int i in new int[]{-1,1}){L(ink,50,22*i,34,35*i,126);L(color,29,22*i,34,35*i,126);L(ink,45,41*i,-16,88*i,46);L(color,26,41*i,-16,88*i,46);}
  P(color,9,-41,-38,41,-38,31,43,-32,43);
  P(a,0,-41,-38,41,-38,-32,-18,-32,32);
  P(color,9,-31,-111,36,-111,36,-51,-31,-51);P(a,0,-31,-111,36,-111,-21,-99,-31,-75);g.Restore(r);
 }
 static void voiceMastery(){
  var r=g.Save();g.TranslateTransform(256,256);g.RotateTransform(-11);g.TranslateTransform(-256,-256);
  // A gold keycap with a stepped shoulder and deep bevel.
  P("C7600C",12,77,177,102,143,249,143,278,173,292,332,269,362,94,362,67,336);
  P("FFAA0C",0,77,177,96,202,109,324,94,362,67,336);
  P("FFDC33",0,109,324,250,324,269,362,94,362);
  P("FFEE74",7,102,143,249,143,273,164,273,306,250,329,109,329,87,306,87,163);
  P(w,0,103,143,244,143,215,154,108,154,87,180,87,163);
  P("092740",5,117,162,239,162,252,177,252,295,238,310,117,310,105,296,105,176);
  P("005574",0,117,162,239,162,252,177,252,195,105,278,105,176);
  text("E",179,232,94,111,w,"80FFF2",7);
  // The central pulse passes through the cap and leaves a white-hot beam.
  P("FFC519",9,274,186,326,105,323,163,415,139,347,199);
  P("FFF597",0,274,186,326,105,310,172,415,139,304,192);
  P("F39C13",9,281,312,317,398,325,347,393,372,345,299);
  P("FFE852",0,281,312,317,398,310,331,393,372,333,316);
  P("03DAD6",10,234,248,282,232,307,181,332,261,353,212,450,234,373,262,328,331,302,250,289,274,236,269);
  P(w,0,232,255,288,242,305,209,331,289,361,229,448,234,369,248,328,310,303,228,290,261,232,262);
  g.Restore(r);star(142,159,29);star(403,292,25);
 }
 static void draw(string key){
  switch(key){
   case "VoiceMastery":voiceMastery();break;
   case "Spectrum":spectrum();break;
   case "VIP":crown();break;
   case "EchoBoard":board();break;
   case "Finishers":sparkBurst();break;
   case "PremiumBeam":premium();break;
   case "BoostCoins":boost(false);break;
   case "BoostXP":boost(true);break;
   case "Loadouts":
    for(int i=-1;i<=1;i++){var r=g.Save();g.TranslateTransform(256+i*55,242+Math.Abs(i)*12);g.RotateTransform(i*24);P(i<0?"DE48F6":i>0?"FFC12B":"31DBFB",10,-77,-113,77,-113,77,113,-77,113);P(ink,0,-63,-89,63,-89,63,72,-63,72);L(w,8,-57,-102,35,-102);L(w,8,-39,91,39,91);g.Restore(r);}
    L(w,24,211,231,301,231);L(w,24,256,186,256,276);star(163,117,33);break;
   case "DoubleXP":
    P("853ADC",12,256,67,399,145,386,301,256,419,126,301,113,145);
    P(a,0,256,67,399,145,256,107,113,145);P(c,0,256,418,140,287,256,345,370,287);
    text("2x",259,181,168,92,"FFFCE0","FFD43B",10);text("XP",252,286,249,94,w,a,11);star(388,187,31);star(119,311,22);break;
   case "DoubleSpeed":
    for(int i=0;i<3;i++)P(a,6,88+i*18,173+i*48,205+i*18,173+i*48,175+i*18,202+i*48,54+i*18,202+i*48);
    bolt();text("2x",296,328,181,104,w,"8DF9FF",12);star(401,170,35);break;
   case "Aura":
    P(b,9,246,412,137,363,85,242,156,293,135,125,207,203,260,49,304,195,390,107,366,262,438,205,385,343,315,406);
    P(a,0,232,398,134,267,205,299,196,194,232,227,257,114,296,245,353,191,340,280,397,248,310,394);
    avatar(256,269,.88f,"492371",false);star(129,219,32);star(365,335,38);break;
   case "Afterimage":
    avatar(154,265,.74f,c,true);avatar(221,253,.87f,b,true);L(a,9,62,231,209,227);L(a,10,86,280,169,280);avatar(309,245,1.02f,w,true);star(394,160,35);break;
   case "Freerunner":
    for(int i=1;i>=0;i--)P(i==1?b:a,9,87,333+i*47,190,250+i*47,290,333+i*47,232,333+i*47,190,304+i*47,147,333+i*47);
    avatar(291,194,.86f,w,true);L(a,9,234,397,381,332);L(w,7,298,400,376,366);star(135,180,33);break;
  }
  star(96,343,14);star(389,353,19);star(194,69,15);
 }
 static void Main(string[] args){
 string[] items={"Spectrum 83F6FF 2367CE 073B81","PremiumBeam FF87F9 7736D9 4122AF","VIP FFE568 C46F19 73300B","DoubleXP F2AAFF 8440DF 3A198D","DoubleSpeed 65F9FF 1267D1 00397F","EchoBoard 55F8FA 007BAB 003F69","Freerunner CFFF34 5CB610 24743F","Afterimage 7DFFFF 1685E2 14539E","Aura FFD2FC E22DD7 821EB6","Loadouts 87EDFF 386BD4 3433A3","Finishers FFD539 F44023 A41835","BoostXP 96FAFF 027CEB 084AB8","BoostCoins FFEA67 E5780E C63520","VoiceMastery FFE35B 008894 014764"};
 string root="assets/store";Directory.CreateDirectory(root);
 using(var sheet=new Bitmap(1000,900))using(var page=Graphics.FromImage(sheet)){
 page.Clear(col("11162C"));int i=0;
 foreach(string item in items){var data=item.Split(' ');a=data[1];b=data[2];c=data[3];string key=data[0];
 if(args.Length>0 && args[0]!=key){i++;continue;}
 using(var bm=new Bitmap(1536,1536))using(g=Graphics.FromImage(bm)){
 g.SmoothingMode=SmoothingMode.AntiAlias;g.ScaleTransform(3,3);baseArt(i);draw(key);
 using(var png=new Bitmap(512,512))using(var paint=Graphics.FromImage(png)){
 paint.InterpolationMode=InterpolationMode.HighQualityBicubic;paint.DrawImage(bm,0,0,512,512);png.Save(root+"/"+key+".png",ImageFormat.Png);
 int x=100+(i%5)*200,y=103+i/5*290;var state=page.Save();var crop=new GraphicsPath();crop.AddEllipse(x-89,y-89,178,178);page.SetClip(crop);page.InterpolationMode=InterpolationMode.HighQualityBicubic;page.DrawImage(png,x-89,y-89,178,178);page.Restore(state);
 page.DrawString(key,new Font("Arial",13,FontStyle.Bold),Brushes.White,x,203+i/5*290,new StringFormat{Alignment=StringAlignment.Center});
 page.DrawImage(png,x-23,y+131,46,46);i++;
 }}}
 if(args.Length==0)sheet.Save(root+"/Preview.png");}
 }
}
