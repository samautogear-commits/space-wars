// Every sound of Space Wars, made from noise and waves. No recordings.
using System; using System.IO; using System.Collections.Generic; using System.Threading.Tasks;
public static class Snd {
  const int SR=32000; static string dir; delegate double Fn(double t,Random r);
  static void Save(string n,double[] b,double peak){double m=1e-6;foreach(var x in b)m=Math.Max(m,Math.Abs(x));double g=peak/m*32000;
    using(var w=new BinaryWriter(File.Create(dir+"/"+n+".wav"))){int len=b.Length*2;w.Write("RIFF".ToCharArray());w.Write(36+len);w.Write("WAVEfmt ".ToCharArray());w.Write(16);w.Write((short)1);w.Write((short)1);w.Write(SR);w.Write(SR*2);w.Write((short)2);w.Write((short)16);w.Write("data".ToCharArray());w.Write(len);foreach(var x in b)w.Write((short)(x*g));}}
  static double[] Mk(double s,int seed,Fn f,double drive){var b=new double[(int)(s*SR)];var r=new Random(seed);for(int i=0;i<b.Length;i++)b[i]=drive>0?Math.Tanh(f((double)i/SR,r)*drive):f((double)i/SR,r);int fo=Math.Min(b.Length/4,SR/50);for(int i=0;i<fo;i++)b[b.Length-1-i]*=(double)i/fo;return b;}
  static void One(string n,double s,int seed,double peak,Fn f,double drive=0,double echo=0){var b=Mk(s,seed,f,drive);if(echo>0){int[] d={1130,1877,2741,4111,5903};for(int k=0;k<5;k++)for(int i=b.Length-1;i>=d[k];i--)b[i]+=b[i-d[k]]*echo*(1-k*.13);for(int i=0;i<SR/30;i++)b[b.Length-1-i]*=i/(SR/30.0);}Save(n,b,peak);}
  static void Loop(string n,double s,int seed,double pk,Fn f){int x=SR/2;var a=Mk(s+.55,seed,f,0);var b=new double[(int)(s*SR)];for(int i=0;i<b.Length;i++)b[i]=a[i];for(int i=0;i<x;i++){double g=(double)i/x;b[i]=a[i]*Math.Sqrt(g)+a[b.Length+i]*Math.Sqrt(1-g);}Save(n,b,pk);}
  class LP{double a,b;public double Lo(double x,double f){double k=1-Math.Exp(-6.283*Math.Max(10,f)/SR);a+=k*(x-a);b+=k*(a-b);return b;}double c,d;public double Bp(double x,double f1,double f2){double y=Lo(x,f2);double k=1-Math.Exp(-6.283*f1/SR);c+=k*(y-c);d+=k*(c-d);return y-c;}}
  class Osc{double p;public double Sin(double f){p+=f/SR;return Math.Sin(p*6.28318);}public double Saw(double f){p+=f/SR;return (p%1)*2-1;}public double Sq(double f){p+=f/SR;return (p%1)<.5?1:-1;}}
  static double E(double t,double d){return t<0?0:Math.Exp(-t/d);} static double S(double p){return Math.Sin(p*6.28318);} static double W(Random r){return r.NextDouble()*2-1;} static double Hum(double u){return u<0||u>1?0:Math.Sin(u*Math.PI);}
  // an energy gun: a hard click, a falling tone with a rough edge, a low body and air behind
  static void Gun(string n,int seed,double f0,double f1,double fall,double dec,double body,double noise,double rough){var o=new Osc();var o2=new Osc();var l=new LP();var h=new LP();
    One(n,dec*5+.25,seed,.85,(t,r)=>{double f=f1+(f0-f1)*E(t,fall);double x=o.Sin(f)*.8+o2.Saw(f*.5)*rough;return x*E(t,dec)+S(body*t-body*.35*t*t)*E(t,.07)*1.1+l.Lo(W(r),1200+5000*E(t,.05))*E(t,.06)*noise+W(r)*E(t,.003)*.8+h.Bp(W(r),300,1500)*E(t,.22)*.18;},1.5,.16);}
  static void Boom(string n,int seed,double s,double lo,double pk){var a=new LP();var b=new LP();var c=new LP();double cr=0;One(n,s,seed,pk,(t,r)=>{if(r.NextDouble()<.004*E(t,s*.3))cr=W(r)*2;cr*=.96;return a.Lo(W(r),4200*E(t,.10)+110)*E(t,s*.17)*5+S(lo*t-lo*.18*t*t/s)*E(t,s*.16)*2.2+b.Bp(W(r),200,900)*E(t-.05,s*.22)*1.4+c.Bp(cr,700,5000)*.5+W(r)*E(t,.006);},1.4,.14);}
  static void Step(string n,int seed,double f1,double f2,double d,double thump,double grit){var l=new LP();One(n,.24,seed,.5,(t,r)=>l.Bp(r.NextDouble()<grit?W(r)*2.4:W(r)*.25,f1,f2)*(E(t,d)+.45*E(t-.055,d*.8))+S(thump*t)*E(t,.022)*.7);}
  static void Metal(string n,int seed,double p,double dec,double nz,double pk){double[] f={1,1.483,2.257,2.871,3.93,5.21,6.77,8.1};var l=new LP();One(n,Math.Min(2,dec*5+.2),seed,pk,(t,r)=>{double v=0;for(int i=0;i<8;i++)v+=S(f[i]*p*t+i*.31)*E(t,dec/(1+i*.4))/(1+i*.25);return v*.6+l.Bp(W(r),1500,9000)*E(t,.02)*nz;},0,.1);}
  public static void Run(string d){dir=d;var a=new List<Action>{
    ()=>Gun("shot0",1,1500,240,.035,.075,120,.9,.35),()=>Gun("shot1",2,2300,420,.025,.05,170,.8,.25),()=>Gun("shot2",3,900,130,.05,.11,80,1.5,.6),()=>Gun("shot3",4,2900,170,.07,.20,70,1.3,.4),()=>Gun("shot4",5,1200,180,.05,.12,95,1.1,.55),()=>Gun("shot5",6,1900,650,.05,.09,210,.5,.15),
    ()=>{var o=new Osc();var p=new Osc();One("orb",.7,7,.7,(t,r)=>(o.Sin(420+260*S(t*17)+300*E(t,.1))+p.Sin(640-300*t))*E(t,.16)*Math.Min(1,t*80)+S(90*t)*E(t,.1),1.2,.15);},
    ()=>{var l=new LP();var o=new Osc();One("swing",.45,8,.6,(t,r)=>{double u=Hum(t/.42);return l.Bp(W(r),250+500*u,700+2600*u)*u*u*1.6+(o.Saw(88+60*u)*.6+S(132*t))*u*.5;},1.2);},
    ()=>{var l=new LP();One("swish",.3,9,.4,(t,r)=>{double u=Hum(t/.28);return l.Bp(W(r),500+900*u,1500+3500*u)*u*u;});},
    ()=>{var l=new LP();var o=new Osc();One("clash",.6,10,.85,(t,r)=>(o.Saw(170+W(r)*60)*.7+l.Bp(W(r),1200,9000)*1.6)*E(t,.11)*(.6+.4*S(55*t))+S(2100*t)*E(t,.05)*.5+S(75*t)*E(t,.08),1.6,.15);},
    ()=>{var l=new LP();One("cut",.45,11,.75,(t,r)=>l.Bp(W(r),700,5500)*E(t,.07)*(1+.6*S(70*t))*1.5+S(110*t-120*t*t)*E(t,.07)*1.2,1.5);},
    ()=>{var l=new LP();One("thud",.3,12,.7,(t,r)=>S(105*t-130*t*t)*E(t,.06)*1.4+l.Lo(W(r),900)*E(t,.03)*2);},
    ()=>{var o=new Osc();var l=new LP();One("deflect",.55,13,.7,(t,r)=>o.Sin(700+1900*E(t,.06)+80*S(t*60))*E(t,.12)+l.Bp(W(r),1500,8000)*E(t,.05),1.3,.18);},
    ()=>{var l=new LP();var o=new Osc();One("whizz",.38,14,.45,(t,r)=>(l.Bp(W(r),500,1400+2600*(1-t/.38))+o.Sin(1500-2600*t)*.35)*Math.Pow(Hum(t/.36),2));},
    ()=>{var l=new LP();One("ping",.28,15,.5,(t,r)=>S(2700*t-1500*t*t)*E(t,.04)*.6+l.Bp(W(r),900,6000)*E(t,.025)*1.4);},()=>Metal("clink",16,1900,.05,.5,.4),
    ()=>Boom("boom1",17,1.9,62,.92),()=>Boom("boom2",18,3.6,44,.97),()=>Boom("crash",19,1.5,90,.8),
    ()=>{var o=new Osc();var l=new LP();One("cannon",1.3,20,.95,(t,r)=>o.Saw(95+520*E(t,.05))*E(t,.14)*.8+S(52*t-9*t*t)*E(t,.26)*1.6+l.Lo(W(r),4000*E(t,.09)+150)*E(t,.17)*3,1.6,.16);},
    ()=>{var l=new LP();One("rocket",1.4,21,.8,(t,r)=>l.Bp(W(r),140,700+2200*E(t,.2))*Math.Min(1,t*30)*E(t,.42)*2+S(65*t)*E(t,.12)*.8,1.2);},
    ()=>{var l=new LP();double cr=0;One("flame",1.6,22,.7,(t,r)=>{if(r.NextDouble()<.003)cr=W(r);cr*=.98;return l.Bp(W(r),90,1500)*Math.Min(1,t*12)*(t<.7?1:E(t-.7,.3))*(1+.3*S(11*t))+cr*.3;});},
    ()=>{var l=new LP();double z=0;One("zap",.7,23,.8,(t,r)=>{if(r.NextDouble()<.02)z=W(r)*2;z*=.985;return l.Lo((z*2+W(r)*.5)*(S(75*t)>0?1:.25),7000)*E(t,.2);},1.4);},
    ()=>{var l=new LP();One("push",1.0,24,.85,(t,r)=>S(58*t+40*E(t,.1)*t)*E(t,.22)*1.6+l.Lo(W(r),180+1500*Hum(t/.5))*Hum(Math.Min(1,t/.7))*1.8,1.2,.2);},
    ()=>{var l=new LP();One("dash",.5,25,.6,(t,r)=>l.Bp(W(r),200+800*t,1200+5000*t)*Math.Pow(Hum(t/.48),1.5)*1.5+S(140*t+300*t*t)*Hum(t/.4)*.3);},
    ()=>{var a1=new Osc();var a2=new Osc();var a3=new Osc();var l=new LP();One("horn",2.6,26,.8,(t,r)=>{double e=Math.Min(1,t*7)*(t>1.7?E(t-1.7,.3):1);return l.Lo(a1.Saw(98)+a2.Saw(147.4)+a3.Saw(196.8),500+1400*Math.Min(1,t*3))*e;},1.3,.2);},
    ()=>{var o=new Osc();One("scan",.8,27,.5,(t,r)=>{double q=t%.13;return o.Sin(900+2600*q)*E(q,.05)*E(t,.35);},0,.2);},
    ()=>One("heal",1.6,28,.45,(t,r)=>{double v=0;double[] n={392,523,659,784,1047};for(int i=0;i<5;i++)v+=t<i*.08?0:(S(n[i]*t)+.3*S(n[i]*2.01*t))*E(t-i*.08,.4);return v;},0,.15),
    ()=>{var l=new LP();One("place",.5,29,.6,(t,r)=>(l.Lo(W(r),1800)*E(t,.02)*3+S(160*t)*E(t,.04))+(t>.16?S(1250*t)*E(t-.16,.04)*.5:0)+(t>.28?S(1700*t)*E(t-.28,.05)*.5:0));},
    ()=>{var o=new Osc();var p=new Osc();One("field",1.4,30,.6,(t,r)=>(o.Saw(70+110*Math.Min(1,t*3))*.35+p.Sin(420+500*Math.Min(1,t*2)+20*S(t*9))*.6)*Math.Min(1,t*9)*E(t,.45)+W(r)*E(t,.05)*.5,1.2,.2);},
    ()=>{var l=new LP();One("flash",1.9,31,.9,(t,r)=>l.Lo(W(r),6000*E(t,.08)+300)*E(t,.12)*3+S(3150*t)*E(t,.6)*.35+S(70*t)*E(t,.1),1.4);},
    ()=>{var l=new LP();One("vent",.9,32,.5,(t,r)=>l.Bp(W(r),1500,7000)*Math.Min(1,t*40)*E(t,.25));},()=>{var l=new LP();One("cool",.5,33,.55,(t,r)=>S(880*t+1500*t*t)*E(t,.12)*.6+l.Bp(W(r),2500,8000)*E(t,.08));},
    ()=>{var l=new LP();One("roll",.55,34,.45,(t,r)=>l.Bp(W(r),150,1300)*(Hum(t/.25)+Hum((t-.24)/.26)*.8));},()=>{var l=new LP();One("jump",.25,35,.35,(t,r)=>l.Bp(W(r),200,1500)*Hum(t/.22));},
    ()=>{var l=new LP();One("land",.32,36,.6,(t,r)=>S(80*t)*E(t,.05)*1.3+l.Lo(W(r),1300)*E(t,.05)*2);},()=>{var l=new LP();One("fall",.7,37,.6,(t,r)=>(S(70*t)*E(t,.07)+l.Lo(W(r),900)*E(t,.05)*2)+(t>.22?(S(95*t)*E(t-.22,.05)+l.Lo(W(r),1500)*E(t-.22,.05)):0));},
    ()=>{var c=new double[26];var f=new double[26];var q=new Random(5);for(int i=0;i<26;i++){c[i]=q.NextDouble()*q.NextDouble()*.7;f[i]=2300+q.NextDouble()*6500;}var l=new LP();One("glass",1.3,38,.7,(t,r)=>{double v=l.Bp(W(r),2500,12000)*E(t,.06)*2;for(int i=0;i<26;i++)if(t>c[i])v+=S(f[i]*t)*E(t-c[i],.05)*.35;return v;});},
    ()=>{var l=new LP();var m=new LP();One("stomp",1.2,39,.95,(t,r)=>S(48*t-8*t*t)*E(t,.16)*2+l.Lo(W(r),700*E(t,.1)+90)*E(t,.16)*3+m.Bp(W(r),1500,4000)*E(t-.12,.12)*.5+S(310*t)*E(t-.05,.09)*.25,1.4);},
    ()=>{var o=new Osc();var l=new LP();One("engine",1.8,40,.6,(t,r)=>{double u=Math.Min(1,t/1.2);return (o.Saw(40+130*u*u)*.7+l.Bp(W(r),150,500+2500*u)*.9)*Math.Min(1,t*5)*(t>1.2?E(t-1.2,.25):1);});},
    ()=>One("tick",.07,41,.5,(t,r)=>S(1900*t)*E(t,.010)+W(r)*E(t,.002)*.4),()=>One("tick2",.2,42,.6,(t,r)=>S(1250*t)*E(t,.03)+(t>.05?S(1870*t)*E(t-.05,.045):0)),
    ()=>One("click",.09,43,.4,(t,r)=>S(1050*t)*E(t,.014)+S(2100*t)*E(t,.006)*.4),()=>One("hover",.05,44,.14,(t,r)=>S(1500*t)*E(t,.008)),()=>One("deny",.28,45,.4,(t,r)=>(S(210*t)+.5*S(420*t))*E(t%.12,.05)*(t<.24?1:0)),
    ()=>One("level",2.4,46,.6,(t,r)=>{double v=0;double[] n={523,784,1047,1319,1568};for(int i=0;i<5;i++){double q=t-i*.11;if(q>0)v+=(S(n[i]*q)+.4*S(n[i]*2*q)+.2*S(n[i]*.5*q))*E(q,.55);}return v;},0,.15),
    ()=>Step("step_snow",47,900,5200,.055,70,.5),()=>Step("step_sand",48,600,3800,.05,60,.8),()=>Step("step_mud",49,250,1500,.05,80,.9),()=>Step("step_hard",50,700,3600,.018,120,1),
    ()=>{var l=new LP();var m=new LP();One("far1",3.2,51,.6,(t,r)=>l.Lo(W(r),260*E(t,.7)+45)*(E(t,.6)+.6*E(t-.5,.5)*(t>.5?1:0))*4+m.Lo(S(38*t)*E(t,.6),200));},
    ()=>{var l=new LP();var o=new Osc();One("far2",2.4,52,.45,(t,r)=>{double q=t%.17;return l.Lo((o.Saw(160+700*E(q,.04))*E(q,.05)+W(r)*E(q,.03))*(t<1.3?1:0),650);},0,.3);},
    ()=>{var l=new LP();var o=new Osc();One("flyby",3.4,53,.65,(t,r)=>{double u=(t-1.6)/1.0;double g=1/(1+u*u*4);double f=1-.32*Math.Atan(u*3)/1.57;return (l.Bp(W(r),160*f,1300*f)*1.4+o.Saw(118*f)*.35)*g*Math.Min(1,t*3);});},
    ()=>{var o=new Osc();var p=new Osc();var l=new LP();Loop("loop_hum",4,54,.5,(t,r)=>o.Sin(62)*.8+p.Sin(93.25)*.5+S(187*t)*.18*(1+.4*S(t*2.5))+l.Bp(W(r),200,800)*.35);},
    ()=>{var l=new LP();var m=new LP();Loop("loop_jet",4,55,.55,(t,r)=>l.Bp(W(r),90,900)*1.4+m.Bp(W(r),1800,4200)*.3+S(110*t)*.22+S(165.5*t)*.1);},
    ()=>{var l=new LP();var o=new Osc();Loop("loop_walk",4,56,.45,(t,r)=>o.Saw(41)*.25+S(82*t)*.35+l.Bp(W(r),120,500)*.6+S(740*t+3*S(t*.5))*.03);},
    ()=>{var l=new LP();var m=new LP();Loop("amb_wind",12,57,.5,(t,r)=>l.Bp(W(r),130,420+240*S(t/12)+130*S(t/4))*(1+.45*S(t/6))+m.Bp(W(r),900,1500+500*S(t/4))*.13*(1+S(t/3)));},
    ()=>{var l=new LP();Loop("amb_jungle",14,58,.42,(t,r)=>{double v=l.Bp(W(r),800,5000)*.5;for(int i=0;i<6;i++){double q=t-(.8+i*2.1);if(q>0&&q<.9){double u=q%.15;v+=S((1300+i*410+700*S(u*6))*q)*Hum(u/.15)*.16;}}return v+S(4100*t)*(S(14*t)>.2?1:0)*(S(t/7)>0?.05:0);});},
    ()=>{var l=new LP();var m=new LP();double b=0;Loop("amb_lava",10,59,.5,(t,r)=>{if(r.NextDouble()<.00025)b=1;b*=.9995;return l.Lo(W(r),120)*3+b*m.Bp(W(r),90,420)*2.2;});},
    ()=>{var l=new LP();var m=new LP();Loop("amb_rain",7,60,.4,(t,r)=>l.Bp(W(r),700,5600)*.7+(r.NextDouble()<.002?W(r)*1.6:0)+m.Lo(W(r),110)*1.2);},
    ()=>{var l=new LP();var m=new LP();Loop("amb_sea",12,61,.5,(t,r)=>{double w=.5+.5*S(t/6-.2),w2=.5+.5*S(t/4);return l.Lo(W(r),300+900*w)*(.25+.75*w*w)*1.6+m.Bp(W(r),1200,5000)*w2*w2*.35;});},
    ()=>{var l=new LP();var o=new Osc();var p=new Osc();Loop("amb_ship",8,62,.42,(t,r)=>o.Sin(50)*.7+p.Sin(75.25)*.4+l.Lo(W(r),240)*1.6+S(400*t)*.03*(1+S(t/2)));}};
    Parallel.ForEach(a,new ParallelOptions{MaxDegreeOfParallelism=3},x=>x());Console.WriteLine(a.Count+" sounds");}
}
