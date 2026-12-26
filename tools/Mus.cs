// The music of Galactic Overrun. All synthesised here: strings, horns, choir, drums and a few old synthesisers.
using System; using System.IO; using System.Collections.Generic; using System.Threading.Tasks;
public class Mus {
  const int SR=32000; static string dir;
  float[] L,R; int N; Random rnd; double beat;
  Mus(double sec,int seed,double bpm){N=(int)(sec*SR);L=new float[N];R=new float[N];rnd=new Random(seed);beat=60/bpm;}
  static double S(double p){return Math.Sin(p*2*Math.PI);} static double E(double t,double d){return Math.Exp(-t/d);} double W(){return rnd.NextDouble()*2-1;}
  static double Hz(double n){return 440*Math.Pow(2,(n-69)/12);}
  void Add(int i,double v,double pan){i%=N;if(i<0)i+=N;L[i]+=(float)(v*Math.Sqrt(1-pan));R[i]+=(float)(v*Math.Sqrt(pan));}
  // ---- instruments ----
  void Piano(double t,double n,double v,double pan){ // felt hammers: few overtones, long gentle ring
    double f=Hz(n);int s=(int)(t*SR);double ring=Math.Min(5.5,3.4*Math.Sqrt(220/f));int len=(int)(Math.Min(7,ring*2)*SR);
    double[] ph=new double[7],inc=new double[7],am=new double[7],de=new double[7];
    for(int k=0;k<7;k++){double m=k+1;inc[k]=f*m*Math.Sqrt(1+.00035*m*m)/SR;am[k]=v*Math.Pow(.42+.12*v,k)*(k==1?1.15:1);if(f*m>5200)am[k]=0;de[k]=Math.Exp(-1.0/(SR*ring/(1+.62*k)));ph[k]=k*.13;}
    double lp=0;for(int i=0;i<len;i++){double y=0;for(int k=0;k<7;k++){ph[k]+=inc[k];y+=S(ph[k])*am[k];am[k]*=de[k];}
      double q=(double)i/SR;if(q<.03){lp+=.08*(W()-lp);y+=lp*v*1.2*(1-q/.03);}
      double e=Math.Min(1,q/.006)*Math.Min(1,(len-i)/(SR*.4));Add(s+i,y*e,pan);}}
  void Pad(double t,double n,double dur,double v,double pan,double bright){ // slow strings, five players a little apart
    double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+1.6)*SR);double[] p={.1,.37,.62,.81,.05},d={1,1.0035,.9968,1.0062,.9941};double a=0,b=0,k=1-Math.Exp(-6.283*Math.Min(4200,f*bright)/SR);
    for(int i=0;i<len;i++){double q=(double)i/SR,x=0;for(int j=0;j<5;j++){p[j]+=f*d[j]*(1+.0022*S((4.4+j*.23)*q+j*.3))/SR;x+=(p[j]%1)*2-1;}a+=k*(x*.2-a);b+=k*(a-b);
      double e=Math.Min(1,q/.9)*(q>dur?Math.Max(0,1-(q-dur)/1.6):1);e=e*e*(3-2*e);Add(s+i,b*v*e,pan);}}
  void Stac(double t,double n,double v,double pan){double f=Hz(n);int s=(int)(t*SR),len=(int)(.34*SR);double p=0,p2=.4,a=0,b=0;for(int i=0;i<len;i++){double q=(double)i/SR;p+=f/SR;p2+=f*1.005/SR;double x=(p%1)+(p2%1)-1;double k=1-Math.Exp(-6.283*(f*3+2600*E(q,.05))/SR);a+=k*(x-a);b+=k*(a-b);Add(s+i,b*v*Math.Min(1,q/.008)*E(q,.13)*Math.Min(1,(len-i)/500.0),pan);}}
  void Horn(double t,double n,double dur,double v,double pan){double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+.35)*SR);double[] p={0,.3,.7};double a=0,b=0;for(int i=0;i<len;i++){double q=(double)i/SR;double e=Math.Min(1,q/.07)*(q>dur?Math.Max(0,1-(q-dur)/.35):1)*(.82+.18*Math.Min(1,q/.4));double sl=1-.012*E(q,.04),x=0;for(int j=0;j<3;j++){p[j]+=f*sl*(1+(j-1)*.0028+.0025*S(5.2*q)*Math.Min(1,q))/SR;x+=(p[j]%1)*2-1;}double k=1-Math.Exp(-6.283*Math.Min(5200,f*(1.2+4.6*e*v*2.2))/SR);a+=k*(x*.33-a);b+=k*(a-b);Add(s+i,b*v*e*1.5,pan);}}
  class F{double y1,y2,x1,x2;double b0,b2,a1,a2;public F(double f,double q){double w=6.28318*f/SR,al=Math.Sin(w)/(2*q),a0=1+al;b0=al/a0;b2=-al/a0;a1=-2*Math.Cos(w)/a0;a2=(1-al)/a0;}public double Go(double x){double y=b0*x+b2*x2-a1*y1-a2*y2;x2=x1;x1=x;y2=y1;y1=y;return y;}}
  void Choir(double t,double n,double dur,double v,double pan,int vow,double att){ // men and women on an open vowel
    double[][] fm={new[]{700,1150,2600.0},new[]{420,820,2500.0},new[]{330,750,2300.0}};double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+.9)*SR);var fs=new F[3];for(int i=0;i<3;i++)fs[i]=new F(fm[vow][i],5+i*2);double[] p={0,.2,.5,.8},br={0,0,0,0};
    for(int i=0;i<len;i++){double q=(double)i/SR,x=0;for(int j=0;j<4;j++){if(i%800==0)br[j]=W()*.0035;p[j]+=f*(1+br[j]+(j-1.5)*.004+.006*S((4.6+j*.35)*q+j*.21))/SR;double u=p[j]%1;x+=u<.55?Math.Sin(u/.55*Math.PI):-.25;}
      x=x*.25+W()*.02;double y=fs[0].Go(x)*1.0+fs[1].Go(x)*.7+fs[2].Go(x)*.25;double e=Math.Min(1,q/att)*(q>dur?Math.Max(0,1-(q-dur)/.9):1);Add(s+i,y*v*e*2.2,pan);}}
  void Rec(double t,double n,double dur,double v,double pan){ // wooden recorder, kept low and breathy
    double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+.12)*SR);double p=0;var bp=new F(f,3);for(int i=0;i<len;i++){double q=(double)i/SR;p+=f*(1-.01*E(q,.03)+.004*S(5*q)*Math.Min(1,q*1.5))/SR;double e=Math.Min(1,q/.05)*(q>dur?Math.Max(0,1-(q-dur)/.12):1);Add(s+i,(S(p)+.1*S(2*p)+.07*S(3*p)+bp.Go(W())*.35)*v*e,pan);}}
  void Harp(double t,double n,double v,double pan){double f=Hz(n);int s=(int)(t*SR),len=(int)(2.2*SR);for(int i=0;i<len;i++){double q=(double)i/SR;Add(s+i,(S(f*q)*E(q,.7)+.35*S(2*f*q)*E(q,.35)+.14*S(3*f*q)*E(q,.2))*v*Math.Min(1,q/.004)*Math.Min(1,(len-i)/2000.0),pan);}}
  void Taiko(double t,double v,double f,double d){int s=(int)(t*SR);double a=0,b=0;for(int i=0;i<SR*1.4;i++){double q=(double)i/SR;a+=.16*(W()-a);b+=.05*(W()-b);double x=S(f*q+f*.09*(1-E(q,.035)))*E(q,d)*1.2+S(f*1.6*q)*E(q,d*.4)*.35+a*E(q,.018)*1.6+b*E(q,.12)*1.1;Add(s+i,x*v,.5);}}
  void Tick(double t,double v,double pan){int s=(int)(t*SR);double a=0,h=0;for(int i=0;i<SR/6;i++){double q=(double)i/SR;double w=W();a+=.45*(w-a);h+=.1*(a-h);Add(s+i,((a-h)*E(q,.022)+S(210*q)*E(q,.03)*.6)*v,pan);}}
  void Cym(double t,double len,double v){int s=(int)(t*SR);double a=0,h=0;for(int i=0;i<(int)((len+2)*SR);i++){double q=(double)i/SR;double w=W();a+=.7*(w-a);h+=.25*(a-h);double e=q<len?Math.Pow(q/len,2.5):E(q-len,.7);Add(s+i,(a-h)*v*e,.5+.2*S(q*.7));}}
  void Low(double t,double n,double dur,double v){double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+1.5)*SR);double p=0,b=0;for(int i=0;i<len;i++){double q=(double)i/SR;b+=.012*(W()-b);p+=f*(1+.002*S(.23*q))/SR;double e=Math.Min(1,q/1.4)*(q>dur?Math.Max(0,1-(q-dur)/1.5):1);Add(s+i,(S(p)+.4*S(2*p+.3*S(p*.5))+.2*S(3.01*p)+b*2.5)*v*e,.5);}}
  // ---- room, tone and level ----
  void Finish(string name,double wet,double size,double fb,double cut,double peak){
    int[] c={1557,1617,1491,1422,1277,1356,1188,1116},ap={225,556,441};var o=new[]{new float[N],new float[N]};
    Parallel.For(0,2,ch=>{var src=ch==0?L:R;var sum=new double[N*2];foreach(int c0 in c){int d=(int)(c0*size)+ch*37;var buf=new double[d];int p=0;double lp=0;for(int i=0;i<N*2;i++){double y=buf[p];lp=y*.6+lp*.4;buf[p]=src[i%N]+lp*fb;if(++p==d)p=0;sum[i]+=y;}}
      foreach(int a in ap){var buf=new double[a+ch*13];int p=0;for(int i=0;i<N*2;i++){double y=buf[p]-sum[i]*.5;buf[p]=sum[i]+y*.5;if(++p==buf.Length)p=0;sum[i]=y;}}for(int i=0;i<N;i++)o[ch][i]=(float)(sum[i+N]*.125);});
    double la=0,ra=0,k=1-Math.Exp(-6.283*cut/SR);for(int z=0;z<2;z++)for(int i=0;i<N;i++){double l=L[i]+o[0][i]*wet,r=R[i]+o[1][i]*wet;la+=k*(l-la);ra+=k*(r-ra);if(z==1){o[0][i]=(float)la;o[1][i]=(float)ra;}}
    double e2=0;for(int i=0;i<N;i++)e2+=o[0][i]*o[0][i]+o[1][i]*o[1][i];double g=peak/Math.Sqrt(e2/(2*N));
    using(var w=new BinaryWriter(File.Create(dir+"/mus_"+name+".wav"))){int len=N*4;w.Write(new[]{'R','I','F','F'});w.Write(36+len);w.Write("WAVEfmt ".ToCharArray());w.Write(16);w.Write((short)1);w.Write((short)2);w.Write(SR);w.Write(SR*4);w.Write((short)4);w.Write((short)16);w.Write("data".ToCharArray());w.Write(len);
      for(int i=0;i<N;i++){w.Write((short)(Math.Tanh(o[0][i]*g)*31000));w.Write((short)(Math.Tanh(o[1][i]*g)*31000));}}
    Console.WriteLine(name+" "+(N/SR)+" s");}
  // ---- notes written as D4:2 (note, length in beats), _ is a rest ----
  static List<double[]> P(string s){var o=new List<double[]>();foreach(var w in s.Split(new[]{' ','|'},StringSplitOptions.RemoveEmptyEntries)){var a=w.Split(':');double d=double.Parse(a[1],System.Globalization.CultureInfo.InvariantCulture);if(a[0]=="_"){o.Add(new[]{-1,d});continue;}int n="C D EF G A B".IndexOf(a[0][0]);int i=1;if(a[0][i]=='#'){n++;i++;}else if(a[0][i]=='b'){n--;i++;}o.Add(new double[]{n+12*(a[0][i]-'0'+1),d});}return o;}
  delegate void Nt(double t,double n,double d);
  double Play(double t,string s,double tr,Nt f){foreach(var n in P(s)){if(n[0]>=0)f(t,n[0]+tr,n[1]*beat);t+=n[1]*beat;}return t;}
  static int[] Ch(string c){int n="C D EF G A B".IndexOf(c[0]);int i=1;if(c.Length>1&&c[1]=='#'){n++;i++;}else if(c.Length>1&&c[1]=='b'){n--;i++;}string q=c.Substring(i);return q=="m"?new[]{n,n+3,n+7}:q=="M7"?new[]{n,n+4,n+7,n+11}:q=="m9"?new[]{n,n+3,n+7,n+10,n+14}:q=="9"?new[]{n,n+4,n+7,n+14}:q=="s"?new[]{n,n+5,n+7}:new[]{n,n+4,n+7};}
  void Arp(double t,double n,double v,double pan,double br){double f=Hz(n);int s=(int)(t*SR),len=(int)(.5*SR);double p=0,p2=.3,a=0,b=0;for(int i=0;i<len;i++){double q=(double)i/SR;p+=f/SR;p2+=f*1.007/SR;double x=((p%1)<.5?1:-1)*.5+(p2%1)-.5;double k=1-Math.Exp(-6.283*(300+br*E(q,.09))/SR);a+=k*(x-a);b+=k*(a-b);Add(s+i,b*v*Math.Min(1,q/.003)*E(q,.14),pan);}}
  void Bass(double t,double n,double dur,double v){double f=Hz(n);int s=(int)(t*SR),len=(int)((dur+.08)*SR);double p=0,p2=.4,a=0,b=0;for(int i=0;i<len;i++){double q=(double)i/SR;p+=f/SR;p2+=f*.996/SR;double x=(p%1)+(p2%1)-1;double k=1-Math.Exp(-6.283*(120+700*E(q,.12))/SR);a+=k*(x-a);b+=k*(a-b);double e=Math.Min(1,q/.006)*(q>dur?Math.Max(0,1-(q-dur)/.08):1);Add(s+i,b*v*e,.5);}}
  // The Helion theme (in C minor, turning to E flat) and its answer
  const string TA="C4:3 G3:1 | Eb4:2.5 D4:.5 Bb3:1 | C4:1 Eb4:1 Ab4:2 | G4:4 | F4:3 Eb4:1 | D4:1.5 Eb4:.5 F4:2 | Eb4:1 C4:1 Ab3:2 | Bb3:4";
  const string TB="Eb4:2 Bb4:2 | Ab4:1 G4:1 F4:2 | G4:1.5 Ab4:.5 Bb4:2 | C5:3 Bb4:1 | Ab4:2 Eb4:2 | F4:1 G4:1 Ab4:1 F4:1 | G4:2 D4:2 | C4:4";
  static string[] HA={"Cm","Gm","Ab","Eb","Fm","Bb","Ab","Bb"},HB={"Eb","Bb","Eb","Ab","Fm","Bb","G","Cm"};
  void Chord(double q,string ch,double bar,double v,double br){var c=Ch(ch);int lo=36+c[0];if(lo>43)lo-=12;Pad(q,lo,bar,v*1.6,.45,4);Pad(q,48+c[0],bar,v,.3,br);Pad(q,48+c[1],bar,v*.8,.55,br);Pad(q,48+c[2],bar,v*.8,.72,br);}
  static void Menu(){double bpm=76;var m=new Mus(240/bpm*24,71,bpm);double bt=m.beat,bar=4*bt;
    for(int s=0;s<3;s++){double t=s*8*bar;var H=s==1?HB:HA;string T=s==1?TB:TA;
      for(int b=0;b<8;b++){double q=t+b*bar;var c=Ch(H[b]);m.Chord(q,H[b],bar,.10,3.5);for(int i=0;i<16;i++)m.Arp(q+i*bt/4,60+c[(i*2+b)%3]+(i%5==0?12:0),.05+.02*(i%4==0?1:0),.2+.6*((i*7)%16)/16.0,900+600*s);
        if(s>0){m.Taiko(q,.45,46,.5);m.Taiko(q+2.5*bt,.25,58,.3);if(b%4==3)for(int i=0;i<4;i++)m.Taiko(q+(3+i*.25)*bt,.18+.05*i,66,.18);m.Choir(q,48+c[0],bar,.08,.4,1,.6);m.Choir(q,60+c[2]-(c[2]>7?12:0),bar,.07,.65,0,.6);}}
      if(s==0)m.Play(t,T,0,(x,n,d)=>{m.Pad(x,n+12,d,.10,.6,4);m.Harp(x,n+12,.14,.4);});else m.Play(t,T,0,(x,n,d)=>{m.Horn(x,n,d*.95,.20,.6);if(s==2)m.Horn(x,n-12,d*.95,.13,.42);if(s==2)m.Pad(x,n+12,d,.09,.3,6);});
      if(s>0)m.Cym(t-bar,bar,.07);}
    m.Finish("menu",.9,1.7,.86,7000,.15);}
  static void Calm(){double bpm=88;var m=new Mus(240/bpm*24,72,bpm);double bt=m.beat,bar=4*bt;var r=m.rnd;string[] H={"Cm","Ab","Fm","Gm","Cm","Eb","Fm","G"};
    for(int b=0;b<24;b++){double q=b*bar;var c=Ch(H[b%8]);m.Chord(q,H[b%8],bar,.085,2.6);m.Low(q,36+(c[0]>7?c[0]-12:c[0]),bar,.12);int lo=36+(c[0]>7?c[0]-12:c[0]);
      for(int i=0;i<8;i++)if(b>=4&&(i%2==0||r.Next(3)>0))m.Bass(q+i*bt/2,lo+(i==6?7:0),bt*.3,.20);
      for(int i=0;i<16;i++)if(b%8>1&&r.Next(5)>1)m.Arp(q+i*bt/4,60+c[(i*2)%3]+(i%7==0?12:0),.035,.15+.7*r.NextDouble(),500+900*((b%8)/8.0));
      if(b%2==0)m.Taiko(q,.26,48,.4);if(b%4==3)m.Taiko(q+3*bt,.16,64,.2);for(int i=1;i<8;i+=2)if(b>7)m.Tick(q+i*bt/2,.05,.4+.2*(i%4==1?1:0));}
    m.Play(8*bar,TA,0,(x,n,d)=>m.Horn(x,n,d*.9,.085,.62));m.Play(16*bar,TB,0,(x,n,d)=>m.Pad(x,n+12,d,.07,.35,4));
    m.Finish("calm",.9,1.6,.85,5600,.10);}
  static void War2(){double bpm=140;var m=new Mus(240/bpm*40,73,bpm);double bt=m.beat,bar=4*bt;int[] o1={0,0,12,0,0,12,0,10},o2={0,12,7,0,12,7,15,12};
    for(int s=0;s<5;s++){double t=s*8*bar;bool two=s==2||s==4;var H=two?HB:HA;string T=two?TB:TA;
      for(int b=0;b<8;b++){double q=t+b*bar;var c=Ch(H[b]);int rt=36+(c[0]>7?c[0]-12:c[0]);
        for(int i=0;i<8;i++){int n=rt+(b%4==3?o2[i]:o1[i]);m.Bass(q+i*bt/2,n-(n>43?12:0),bt*.32,.30);m.Stac(q+i*bt/2,n+12,.30,.38);m.Stac(q+i*bt/2+bt/4,rt+24,.12,.62);if(s!=3)m.Tick(q+i*bt/2,.07+(i%2)*.05,.4+.2*(i%4==1?1:0));}
        foreach(var h in b%2==0?new[]{0,.75,1.5,2.5,3}:new[]{0,1.5,2,2.75,3.5})m.Taiko(q+h*bt,h==0?.95:.55,h==0?42:60,h==0?.45:.22);m.Taiko(q+bt,.4,150,.09);m.Taiko(q+3*bt,.45,150,.09);
        if(b==7)for(int i=0;i<8;i++)m.Taiko(q+bt*(2+i*.25),.25+.08*i,74-i*3,.18);
        m.Pad(q,48+c[0],bar,.09,.3,7);m.Pad(q,48+c[2],bar,.08,.7,7);
        if(s==3||s==4)foreach(var h in new[]{0,1.5,3}){m.Choir(q+h*bt,60+c[0],bt*.5,.17,.35,0,.04);m.Choir(q+h*bt,48+c[0],bt*.5,.17,.6,1,.04);}
        if(s==3){m.Horn(q,rt+12,bt*1.3,.2,.4);m.Horn(q+2*bt,rt+19,bt*1.3,.16,.44);}}
      if(s==1||s==2||s==4)m.Play(t,T,0,(x,n,d)=>{m.Horn(x,n,d*.92,.27,.58);m.Horn(x,n-12,d*.92,.16,.44);if(s==4)m.Pad(x,n+12,d,.14,.35,8);});
      m.Cym(t-bar+(s==0?40*bar:0),bar,.09);}
    m.Finish("war",.5,1.25,.8,8800,.17);}
  static void End(bool won){double bpm=won?92:66;var m=new Mus(240/bpm*7,74,bpm);double bt=m.beat,bar=4*bt;var H=won?new[]{"Eb","Ab","Bb","C"}:new[]{"Cm","Ab","Fm","Cm"};
    for(int b=0;b<4;b++){double q=b*bar;m.Chord(q,H[b],b==3?bar*1.5:bar,.13,won?6:3);var c=Ch(H[b]);m.Taiko(q,won?.8:.5,44,.6);if(won){m.Taiko(q+bt*2,.4,56,.3);m.Choir(q,60+c[0],bar,.14,.4,0,.1);m.Choir(q,48+c[2],bar,.12,.6,0,.1);}}
    if(won){m.Play(0,"Eb4:1 G4:.5 Ab4:.5 Bb4:2 | C5:2 Ab4:1 C5:1 | D5:2 F4:1 Bb4:1 | C5:6",0,(x,n,d)=>{m.Horn(x,n,d*.95,.28,.58);m.Horn(x,n-12,d*.95,.18,.42);});m.Cym(2*bar,bar,.12);}
    else m.Play(0,"G4:2 Eb4:2 | C4:3 Bb3:1 | Ab3:2 F3:2 | C4:6",0,(x,n,d)=>{m.Horn(x,n,d*.95,.13,.55);m.Pad(x,n,d,.12,.4,4);});
    m.Finish(won?"win":"lose",.9,1.7,.86,7000,.13);}
  public static void Run(string d){dir=d;Parallel.ForEach(new List<Action>{Menu,Calm,War2,()=>End(true),()=>End(false)},new ParallelOptions{MaxDegreeOfParallelism=3},x=>x());}
}
