// Surface painter: 512x512 tileable layers with colour, relief, roughness and height. Everything is computed; no pictures from elsewhere.
// Coordinates run 0..64 as in the old painter (tools/Tex.cs), so every surface keeps the measures the buildings were made for.
using System; using System.IO; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Threading.Tasks;
public class SciTex { const string PRE="s",CUTS=",,"; float Glow(int i){return Em!=null?Em[i]:0;}
  const int S=1024; const float K=64f/S; const int N=14;
  float[] R=new float[S*S],G=new float[S*S],B=new float[S*S],A=new float[S*S],H=new float[S*S],Q=new float[S*S]; float relief=1; Random rnd; int L;
  static int M(int a,int m){return ((a%m)+m)%m;} static float Mf(float a,float m){a%=m;return a<0?a+m:a;}
  static float Hs(int x,int y,int s){uint n=(uint)(x*374761393+y*668265263+s*974634777);n=(n^(n>>13))*1274126177u;n^=n>>16;n*=2246822519u;n^=n>>13;return (n&0xffffff)/16777215f;}
  static float C(float v){return v<0?0:v>1?1:v;} static float Sm(float a,float b,float v){v=C((v-a)/(b-a));return v*v*(3-2*v);} static float Lp(float a,float b,float t){return a+(b-a)*t;}
  static float Gr(int x,int y,int p,int s,float dx,float dy){double a=Hs(M(x,p),M(y,p),s)*6.2831853;return (float)(Math.Cos(a)*dx+Math.Sin(a)*dy);}
  // smooth noise that repeats every 64 units, p waves across: about 0..1, middle 0.5
  static float P(float x,float y,int p,int s){return P2(x,y,p,p,s);}
  static float Gr2(int x,int y,int px,int py,int s,float dx,float dy){double a=Hs(M(x,px),M(y,py),s)*6.2831853;return (float)(Math.Cos(a)*dx+Math.Sin(a)*dy);}
  static float P2(float x,float y,int px,int py,int s){float u=x*px/64,v=y*py/64;int i=(int)Math.Floor(u),j=(int)Math.Floor(v);float fx=u-i,fy=v-j;float a=fx*fx*fx*(fx*(fx*6-15)+10),b=fy*fy*fy*(fy*(fy*6-15)+10);
    float r=Lp(Lp(Gr2(i,j,px,py,s,fx,fy),Gr2(i+1,j,px,py,s,fx-1,fy),a),Lp(Gr2(i,j+1,px,py,s,fx,fy-1),Gr2(i+1,j+1,px,py,s,fx-1,fy-1),a),b);return .5f+r*.72f;}
  static float F(float x,float y,int p,int o,int s){float t=0,a=.5f,w=0;for(int i=0;i<o;i++){t+=P(x,y,p,s+i*17)*a;w+=a;a*=.52f;p*=2;}return t/w;}
  static float F2(float x,float y,int px,int py,int o,int s){float t=0,a=.5f,w=0;for(int i=0;i<o;i++){t+=P2(x,y,px,py,s+i*17)*a;w+=a;a*=.52f;px*=2;py*=2;}return t/w;}
  static float Ri(float x,float y,int p,int o,int s){float t=0,a=.5f,w=0;for(int i=0;i<o;i++){t+=(1-Math.Abs(P(x,y,p,s+i*17)*2-1)*1.6f)*a;w+=a;a*=.5f;p*=2;}return C(t/w);}
  // cells: distance to the border in cells, a number for the cell, distance to its middle
  static float V(float x,float y,int p,int s,float jit,out float id,out float mid){float u=x*p/64,v=y*p/64;int xi=(int)Math.Floor(u),yi=(int)Math.Floor(v);float a=9;float bx=0,by=0;id=0;
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){int cx=M(xi+i,p),cy=M(yi+j,p);float dx=xi+i+.5f+(Hs(cx,cy,s)-.5f)*jit-u,dy=yi+j+.5f+(Hs(cx,cy,s+1)-.5f)*jit-v;float d=dx*dx+dy*dy;if(d<a){a=d;bx=dx;by=dy;id=Hs(cx,cy,s+2);}}
    float e=9;for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){int cx=M(xi+i,p),cy=M(yi+j,p);float dx=xi+i+.5f+(Hs(cx,cy,s)-.5f)*jit-u,dy=yi+j+.5f+(Hs(cx,cy,s+1)-.5f)*jit-v;float qx=dx-bx,qy=dy-by;float l=(float)Math.Sqrt(qx*qx+qy*qy);if(l<.0001f)continue;e=Math.Min(e,((dx+bx)*qx+(dy+by)*qy)*.5f/l);}
    mid=(float)Math.Sqrt(a);return e;}
  static float[] Hx(int c){return new float[]{((c>>16)&255)/255f,((c>>8)&255)/255f,(c&255)/255f};}
  static float[] Pal(int[] p,float t){t=C(t)*(p.Length-1);int i=Math.Min((int)t,p.Length-2);t-=i;float[] a=Hx(p[i]),b=Hx(p[i+1]);return new float[]{Lp(a[0],b[0],t),Lp(a[1],b[1],t),Lp(a[2],b[2],t)};}
  static int[] I(params int[] a){return a;}
  static void Mix(float[] c,int h,float t){float[] d=Hx(h);t=C(t);for(int i=0;i<3;i++)c[i]=Lp(c[i],d[i],t);}
  static void Mul(float[] c,float k){for(int i=0;i<3;i++)c[i]*=k;}
  void Put(int i,float[] c,float h,float q){R[i]=c[0];G[i]=c[1];B[i]=c[2];A[i]=1;H[i]=h;Q[i]=C(q);}
  // one dressed stone: d = distance to its edge in units; gives colour, height, roughness
  void Stone(int i,float x,float y,float d,float id,float gap,float round,int[] pal,int mortar,float moss,int sd){
    float wob=(F(x,y,16,3,sd+5)-.5f)*1.1f;d+=wob*gap*1.3f;float n=F(x,y,6,5,sd+(int)(id*90)*0),fine=F(x+id*31,y+id*17,24,3,sd+3),pit=P(x,y,64,sd+9);
    float chip=Sm(.62f,.72f,F(x+id*40,y,10,3,sd+13))*Sm(round*2.6f,0,d);d-=chip*round*.8f;
    if(d<gap){float m=F(x,y,32,2,sd+21);float[] c=Pal(I(mortar,mortar+0x0c0b0a),m);Mul(c,.72f+.35f*Sm(0,gap,d)+(m-.5f)*.3f);float mm=Sm(.5f,.75f,F(x,y,8,3,sd+31))*moss;Mix(c,0x39431f,mm);Put(i,c,.05f+m*.09f+mm*.08f,.97f);return;}
    float rise=1-(float)Math.Pow(1-C((d-gap)/round),2.4);float cr=Ri(x+id*53,y+id*29,5,3,sd+41);cr=Sm(.93f,.985f,cr)*Sm(.45f,.7f,Hs((int)(id*9999),1,sd));
    float t=.30f+id*.36f+(n-.5f)*.75f+(fine-.5f)*.5f+(rise-.7f)*.22f;float[] k=Pal(pal,t);float hue=Hs((int)(id*9999),3,sd);k[0]*=.965f+hue*.075f;k[2]*=1.03f-hue*.09f;
    float edge=Sm(gap+round*1.2f,gap+round*.35f,d)*rise;Mul(k,1+edge*.13f);Mul(k,1-cr*.55f);if(pit>.72f)Mul(k,1-(pit-.72f)*1.6f);
    float ms=Sm(.50f,.66f,F(x,y,4,5,sd+51)+(1-rise)*.22f+(fine-.5f)*.2f)*moss;float mg=F(x,y,48,2,sd+61);float[] mc=Pal(I(0x26300f,0x44521e,0x66742c),mg);for(int z=0;z<3;z++)k[z]=Lp(k[z],mc[z],ms*.9f);
    float h=.18f+rise*(.55f+id*.14f)+(n-.5f)*.22f+(fine-.5f)*.12f-cr*.22f-Math.Max(0,pit-.72f)*.5f+ms*(.05f+mg*.1f);Put(i,k,h,.86f-(n-.5f)*.25f-edge*.08f+ms*.1f);}
  // distance to the edge of a brick in running bond
  static float Bond(float x,float y,float bw,float bh,float shift,out float id,int s){int row=(int)Math.Floor(y/bh);float xx=Mf(x+(M(row,2)==1?shift:0),64);int c=(int)(xx/bw);float lx=xx-c*bw,ly=y-row*bh;id=Hs(c,M(row,(int)(64/bh)),s);float dx=Math.Min(lx,bw-lx),dy=Math.Min(ly,bh-ly);return Round(dx,dy,.9f);}
  static float Round(float dx,float dy,float r){if(dx<r&&dy<r){float a=r-dx,b=r-dy;return r-(float)Math.Sqrt(a*a+b*b);}return Math.Min(dx,dy);}
  static float Grain(float x,float y,float id,int s,out float ring){float w=(F2(x+id*37,y,2,8,3,s)-.5f)*7;float u=y*1.0f+w+id*50;ring=(float)(.5+.5*Math.Sin(u*2.6+Math.Sin(x*.0981747704*2+id*9)*1.3));return F2(x+id*29,y,3,96,3,s+7);}
  // ---- things laid on a surface
  void Dab(int px,int py,float[] c,float h,float q,float cover,bool wrap){if(wrap){px=M(px,S);py=M(py,S);}else if(px<0||py<0||px>=S||py>=S)return;int i=py*S+px;cover=C(cover);if(cover<=0)return;if(A[i]<.01f){R[i]=c[0];G[i]=c[1];B[i]=c[2];}else{R[i]=Lp(R[i],c[0],cover);G[i]=Lp(G[i],c[1],cover);B[i]=Lp(B[i],c[2],cover);}H[i]=Lp(H[i],h,cover);Q[i]=Lp(Q[i],q,cover);A[i]=Math.Max(A[i],cover);}
  void Leaf(float cx,float cy,double an,float len,float wid,float[] c,float h,float q,bool wrap,float ribs,float dry){float r=Math.Max(len,wid)+1;int x0=(int)((cx-r)/K),x1=(int)((cx+r)/K),y0=(int)((cy-r)/K),y1=(int)((cy+r)/K);float ca=(float)Math.Cos(an),sa=(float)Math.Sin(an);float sd=(float)rnd.NextDouble()*90;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float dx=(x+.5f)*K-cx,dy=(y+.5f)*K-cy;float u=(dx*ca+dy*sa)/len,v=(-dx*sa+dy*ca)/wid;if(Math.Abs(u)>1)continue;v+=u*u*.12f;float w=(float)(Math.Pow(1-Math.Abs(u),.62)*(1-.35*u));w=Math.Min(1,w*1.08f);float saw=ribs>0?(float)Math.Abs(((u*ribs*1.7f+90)%1)-.5f)*.12f:0;float e=(w-saw-Math.Abs(v))*wid/K;if(e<=0)continue;
      float side=v>0?-.16f:.14f;float rib=Sm(.10f,.02f,Math.Abs(v)*wid/K*.09f);float vein=ribs>0?Sm(.16f,.05f,(float)Math.Abs(((u*ribs+Math.Abs(v)*1.5f+90)%1)-.5f)):0;float k=1+side*(.4f+.6f*Math.Abs(v))+rib*.28f+vein*.14f+(P(cx+u*20+sd,cy+v*20,24,9)-.5f)*.28f+dry*(Math.Abs(v)-.4f)*.25f+u*.10f;
      Dab(x,y,new float[]{c[0]*k,c[1]*k,c[2]*k*(1-rib*.1f)},h+(.10f*(1-Math.Abs(v)))-rib*.04f,q,e*1.2f,wrap);}}
  void Blade(float x,float y,double an,float len,float wid,float bend,float[] c,float h,float q,bool wrap,float tip){int n=(int)(len/K*1.3f)+2;double a=an;float px=x,py=y;for(int i=0;i<=n;i++){float t=(float)i/n;float w=wid*(1-(float)Math.Pow(t,1.7))+K*.35f;px+=(float)Math.Cos(a)*len/n;py+=(float)Math.Sin(a)*len/n;a+=bend/n;float nx=-(float)Math.Sin(a),ny=(float)Math.Cos(a);int m=(int)(w/K)+1;
      for(int j=-m;j<=m;j++){float o=j*K;float e=(w-Math.Abs(o))/K+.5f;if(e<=0)continue;float k=.62f+t*(tip-.62f)+(o/w)*.16f+(Math.Abs(o)<w*.22f?.09f:0);Dab((int)((px+nx*o)/K),(int)((py+ny*o)/K),new float[]{c[0]*k,c[1]*k,c[2]*k},h+t*.18f+(1-Math.Abs(o)/w)*.06f,q,e,wrap);}}}
  void Pebble(float cx,float cy,float r,float[] c,float h){float ex=.7f+(float)rnd.NextDouble()*.5f,an=(float)rnd.NextDouble()*3.14f,ca=(float)Math.Cos(an),sa=(float)Math.Sin(an);int m=(int)(r*1.5f/K)+1,px=(int)(cx/K),py=(int)(cy/K);for(int y=-m;y<=m;y++)for(int x=-m;x<=m;x++){float dx=x*K,dy=y*K;float u=(dx*ca+dy*sa)/r,v=(-dx*sa+dy*ca)/(r*ex);float d=(float)Math.Sqrt(u*u+v*v)+(P(cx+dx*3,cy+dy*3,20,77)-.5f)*.35f;if(d>1.18f)continue;if(d>1){Dab(px+x,py+y,new float[]{.08f,.07f,.05f},.2f,.95f,.45f*(1.18f-d)*5,true);continue;}float dome=(float)Math.Sqrt(1-d*d);float k=.72f+dome*.42f+(P(cx+dx*4,cy+dy*4,40,78)-.5f)*.4f;Dab(px+x,py+y,new float[]{c[0]*k,c[1]*k,c[2]*k},h+dome*.35f*Math.Min(1,r),.72f,(1-d)*r/K+.3f,true);}}
  float Rn(){return (float)rnd.NextDouble();} float Rn(float a,float b){return a+(b-a)*(float)rnd.NextDouble();}
  void Soil(int[] pal,float rough,int s,float lump){Each(delegate(int i,float x,float y){float n=F(x,y,4,6,s),f=F(x,y,28,3,s+40),c=Ri(x,y,9,3,s+60);float[] k=Pal(pal,.12f+n*.62f+(f-.5f)*.75f);Mul(k,.86f+.22f*Sm(.3f,.7f,f));Put(i,k,.12f+n*.3f*lump+f*.22f+c*.05f,rough-(f-.5f)*.1f);});}
  delegate void Px(int i,float x,float y); void Each(Px f){for(int y=0;y<S;y++)for(int x=0;x<S;x++)f(y*S+x,(x+.5f)*K,(y+.5f)*K);}
  void Turf(int[] pal,int n,float len,float wid,float gray){for(int i=0;i<n;i++){float t=(float)i/n;float x=Rn(0,64),y=Rn(0,64);float patch=P(x,y,5,91)*.6f+P(x,y,13,92)*.4f;float[] c=Pal(pal,.10f+t*.52f+(patch-.5f)*.9f+Rn(-.14f,.14f));if(Rn()<gray)Mix(c,0xa08d52,.45f);Blade(x,y,Rn(0,6.283f),len*Rn(.6f,1.3f),wid*Rn(.7f,1.2f),Rn(-1.6f,1.6f),c,.15f+t*.5f,.88f,true,1.18f);}}
  // ---- hulls and plates: the square is cut again and again into panels; every point knows its panel and how far the edge is
  float[] Em; List<float[]> Pn; int[] Pi;
  void Cut(float x,float y,float w,float h,float min,float keep){bool sx=w>=min*2,sy=h>=min*2;if((!sx&&!sy)||(Rn()<keep&&w<40&&h<40)){Pn.Add(new float[]{x,y,w,h,Rn(),Rn(),Rn()});return;}bool v=sx&&(!sy||(w>h*1.2f||(Rn()<.5f&&h<=w*1.2f)));float k=Rn();float f=k<.4f?.5f:k<.7f?.375f:.625f;if(v){float a=Math.Max(min,(float)Math.Round(w*f/2)*2);if(w-a<min)a=w/2;Cut(x,y,a,h,min,keep);Cut(x+a,y,w-a,h,min,keep);}else{float a=Math.Max(min,(float)Math.Round(h*f/2)*2);if(h-a<min)a=h/2;Cut(x,y,w,a,min,keep);Cut(x,y+a,w,h-a,min,keep);}}
  void Panels(float min,float keep){Pn=new List<float[]>();Cut(0,0,64,64,min,keep);Pi=new int[S*S];for(int n=0;n<Pn.Count;n++){float[] p=Pn[n];for(int y=(int)(p[1]/K);y<(int)((p[1]+p[3])/K+.01f)&&y<S;y++)for(int x=(int)(p[0]/K);x<(int)((p[0]+p[2])/K+.01f)&&x<S;x++)Pi[y*S+x]=n;}}
  static float Seg(float v,float a,float b){return v>a&&v<b?1:0;}
  void Hull(int[] pal,float min,float keep,float gap,float wear,float rough,int s,float vary){Panels(min,keep);Each(delegate(int i,float x,float y){float[] p=Pn[Pi[i]];float lx=x-p[0],ly=y-p[1],dx=Math.Min(lx,p[2]-lx),dy=Math.Min(ly,p[3]-ly);float d=Round(dx,dy,.5f);
      float n=F(x,y,5,5,s),f=F(x,y,40,2,s+9),st=F2(x,y,40,3,4,s+20);float t=.5f+(p[4]-.5f)*vary+(n-.5f)*.22f+(f-.5f)*.08f;float[] k=Pal(pal,t);float h=.55f+(p[5]>.7f?.12f:0)-(p[5]<.12f?.14f:0),q=rough+(n-.5f)*.25f+(p[6]-.5f)*.12f;
      if(d<gap){Mul(k,.30f);h-=.35f;q=.85f;}else{float rim=Sm(gap+.55f,gap,d);h-=rim*.08f;float chip=Sm(.60f,.74f,F(x,y,22,3,s+31))*rim*wear;Mix(k,0xb9bcc0,chip*.65f);q=Lp(q,.35f,chip);
        float drip=Sm(.56f,.80f,st)*Sm(p[3],0,ly)*wear;Mul(k,1-drip*.34f);float gr=Sm(.52f,.72f,F(x,y,7,4,s+41))*wear;Mul(k,1-gr*.20f);q+=gr*.14f+drip*.1f;
        float sc=Sm(.68f,.80f,F2(x,y,3,120,3,s+51))*wear*Sm(.5f,.7f,F(x,y,4,2,s+52));Mix(k,0xd0d2d4,sc*.35f);
        if(p[2]>=7&&p[3]>=7){float bx=Math.Min(Math.Abs(dx-1.3f),9),by=Math.Min(Math.Abs(dy-1.3f),9);float r=(float)Math.Sqrt(bx*bx+by*by);if(r<.42f){h+=.10f*(1-r/.42f);Mul(k,.82f);}else if(r<.62f)Mul(k,.7f);}
        if(p[6]>.86f&&p[2]>=6&&p[3]>=6&&dx>1.6f&&dy>1.6f){float v=Mf(ly,1.1f);bool slot=v<.5f;if(slot){h-=.3f;Mul(k,.35f);q=.8f;}else h+=.05f;}
        else if(p[6]<.10f&&p[2]>=7&&p[3]>=7&&dx>2&&dy>2){float e=Math.Min(dx-2,dy-2);if(e<.3f){h-=.2f;Mul(k,.5f);}else h+=.07f;}}
      Put(i,k,h,q);});}
  void Bits(int n,float mn,float mx,int[] pal,int s){for(int c=0;c<n;c++){float w=Rn(mn,mx),h=Rn(mn,mx);if(Rn()<.4f){if(Rn()<.5f)w*=2.4f;else h*=2.4f;}float x0=Rn(0,64),y0=Rn(0,64),z=Rn(.15f,.95f);float[] b=Pal(pal,Rn());int kind=rnd.Next(4);int ax=(int)(x0/K),ay=(int)(y0/K),nw=(int)(w/K),nh=(int)(h/K);
      for(int y=0;y<nh;y++)for(int x=0;x<nw;x++){int px=M(ax+x,S),py=M(ay+y,S);int i=py*S+px;float dx=Math.Min(x,nw-1-x)*K,dy=Math.Min(y,nh-1-y)*K,d=Math.Min(dx,dy);float hh=z-Sm(.25f,0,d)*.25f;float m=1;if(kind==1&&d>.4f&&Mf(y*K,.9f)<.35f){hh-=.2f;m=.5f;}if(kind==2&&d>.5f){hh+=.1f;m=1.12f;}if(kind==3&&nh>8&&nw>8){float cx=(x-nw/2)*K,cy=(y-nh/2)*K,r=(float)Math.Sqrt(cx*cx+cy*cy),R0=Math.Min(w,h)*.33f;if(r<R0){hh+=.16f;m=1.1f;}else if(r<R0+.25f)m=.5f;}
        if(d<.12f)m*=.6f;float g=F(px*K,py*K,12,3,s);float[] k=new float[]{b[0]*m*(.75f+g*.5f),b[1]*m*(.75f+g*.5f),b[2]*m*(.75f+g*.5f)};Put(i,k,hh,.45f+(g-.5f)*.3f);}}}
  void Run(int l){L=l;rnd=new Random(l*77+5);relief=1;
    switch(l){
    case 0:Hull(I(0xa9acae,0xc2c4c4,0xd2d3d1,0xe0e0dc),6,.35f,.16f,.8f,.48f,1000,.55f);relief=1.3f;break;
    case 1:Each(delegate(int i,float x,float y){Put(i,Hx(0x24272b),.1f,.8f);});Bits(420,1.5f,7,I(0x4a4e53,0x6b7076,0x8a8f94,0x5c5a55),1100);relief=1.9f;break;
    case 2:Each(delegate(int i,float x,float y){float n=F(x,y,4,5,1200),f=F(x,y,50,2,1201);float sc=Sm(.70f,.80f,F2(x+y*.35f*0,y,2,110,3,1202))*Sm(.5f,.62f,F(x,y,5,3,1203)),s2=Sm(.70f,.80f,F2(x,y,90,3,3,1204))*Sm(.52f,.66f,F(x,y,7,3,1205));float dirt=Sm(.50f,.78f,F(x,y,3,5,1206));float[] k=Pal(I(0xd2d2d0,0xe6e6e4,0xf6f6f4),.5f+(n-.5f)*.7f);Mix(k,0x7c7468,dirt*.26f);Mix(k,0x55585c,(sc+s2)*.5f);Put(i,k,.5f+(n-.5f)*.05f+(f-.5f)*.03f-(sc+s2)*.10f,.42f+dirt*.28f+(f-.5f)*.12f+(sc+s2)*.1f);});relief=.7f;break;
    case 3:Each(delegate(int i,float x,float y){float a=Mf(x,32),b=Mf(y,16);float d=Round(Math.Min(a,32-a),Math.Min(b,16-b),.5f);float n=F(x,y,5,5,1300),f=F(x,y,30,3,1301);float[] k=Pal(I(0x5b6066,0x73787e,0x8b9096),.5f+(n-.5f)*.9f+(f-.5f)*.3f);float h=.5f,q=.48f+(n-.5f)*.35f;if(d<.2f){Mul(k,.35f);h=.15f;q=.9f;}else if(d>1.4f){float u=Mf(x+y,4),v=Mf(x-y,4);int c=((int)(x/2)+(int)(y/2));float cx=Mf(x,2)-1,cy=Mf(y,2)-1;float e=(c&1)==0?Math.Max(Math.Abs(cx+cy)*.7f/.25f,Math.Abs(cx-cy)*.7f/.8f):Math.Max(Math.Abs(cx-cy)*.7f/.25f,Math.Abs(cx+cy)*.7f/.8f);if(e<1){h+=.28f*(1-e*e*.5f);Mul(k,1.16f);q-=.1f;}}
        float w=Sm(.5f,.75f,F(x,y,3,4,1303));Mul(k,1-w*.25f);q+=w*.15f;Put(i,k,h,q);});relief=1.2f;break;
    case 4:Each(delegate(int i,float x,float y){float a=Mf(x,4),b=Mf(y,8);float d=Round(Math.Min(a,4-a),Math.Min(b,8-b),.9f);float n=F(x,y,8,4,1400);if(d>.75f){Put(i,Pal(I(0x07080a,0x14161a),n),.0f,.95f);}else{float[] k=Pal(I(0x4c5056,0x6d7278,0x8d9298),.4f+(n-.5f)+d*.3f);Put(i,k,.6f+.2f*(1-d/.75f),.42f+(n-.5f)*.3f);}});relief=2;break;
    case 5:Panels(16,.3f);Each(delegate(int i,float x,float y){float[] p=Pn[Pi[i]];float lx=x-p[0],ly=y-p[1];float d=Math.Min(Math.Min(lx,p[2]-lx),Math.Min(ly,p[3]-ly));float n=F(x,y,4,6,1500),f=F(x,y,48,2,1501),st=F2(x,y,30,2,4,1502),pit=P(x,y,56,1503);float[] k=Pal(I(0x7d7b76,0x989690,0xb3b0a9),.5f+(n-.5f)*.9f+(p[4]-.5f)*.3f+(f-.5f)*.25f);float h=.5f+(n-.5f)*.12f+(f-.5f)*.05f;float cr=Sm(.965f,.995f,Ri(x,y,4,4,1504))*Sm(.5f,.62f,F(x,y,3,3,1505));Mul(k,1-Sm(.55f,.85f,st)*.3f-cr*.5f);h-=cr*.25f;if(d<.25f){Mul(k,.45f);h-=.3f;}if(pit>.76f){h-=.15f;Mul(k,.8f);}Put(i,k,h,.86f-(n-.5f)*.15f);});relief=1.2f;break;
    case 6:case 12:{bool ship=l==12;Em=new float[S*S];float cw=ship?2:4,ch=ship?4:8;Panels(ship?8:16,.25f);Each(delegate(int i,float x,float y){float[] p=Pn[Pi[i]];int cx=(int)(x/cw),cy=(int)(y/ch);float a=x-cx*cw,b=y-cy*ch;float n=F(x,y,5,4,1600);float lx=x-p[0],ly=y-p[1];float pd=Math.Min(Math.Min(lx,p[2]-lx),Math.Min(ly,p[3]-ly));
        if(ship){float[] k=Pal(I(0x7e8286,0x989c9f,0xb0b3b4),.5f+(p[4]-.5f)*.8f+(n-.5f)*.5f);float h=.5f+(p[5]-.5f)*.35f;if(pd<.14f){Mul(k,.4f);h-=.3f;}bool band=p[6]>.45f;bool win=band&&a>.55f&&a<1.45f&&b>1.3f&&b<2.5f&&Hs(cx,cy,1605)>.35f&&pd>.6f;if(win){float w=Hs(cx,cy,1606);k=w>.25f?new float[]{1,.86f,.62f}:new float[]{.6f,.85f,1};Em[i]=.55f+.45f*Hs(cx,cy,1607);h-=.1f;}Put(i,k,h,win?.2f:.55f+(n-.5f)*.2f);return;}
        float fr=Math.Min(Math.Min(a,cw-a)-.28f,Math.Min(b-.9f,ch-b-.25f));if(fr>0){float lit=Hs(cx,cy,1602),w=Hs(cx,cy,1603);bool on=lit>.52f;float sh=.6f+.4f*Sm(0,4,b);float[] k=on?(w>.3f?new float[]{1*sh,.82f*sh,.55f*sh}:w>.12f?new float[]{.62f*sh,.86f*sh,1*sh}:new float[]{1*sh,.45f*sh,.75f*sh}):Pal(I(0x0d141c,0x1a2632),n+(b/ch-.5f)*.5f);if(on){Em[i]=(.35f+.65f*Hs(cx,cy,1604))*Sm(0,.3f,fr);}Put(i,k,.25f,.08f);}
        else{float[] k=Pal(I(0x4b5058,0x646a72,0x7e848c),.5f+(n-.5f)*.8f+(p[4]-.5f)*.3f);Put(i,k,.6f+(b<.9f?.1f:0),.45f+(n-.5f)*.3f);}});relief=1;break;}
    case 7:Each(delegate(int i,float x,float y){float v=Mf(x+y,16);float e=Math.Min(Math.Abs(v-8),Math.Min(v,16-v));float n=F(x,y,6,5,1700);float wear=Sm(.52f,.64f,F(x,y,9,4,1701)+(n-.5f)*.3f);float[] k=v<8?Hx(0xd9a514):Hx(0x1d1e20);Mul(k,.8f+n*.4f);Mix(k,0x6f7378,wear*.75f);Put(i,k,.5f-wear*.12f,.5f+wear*.1f+(n-.5f)*.2f);});break;
    case 8:Each(delegate(int i,float x,float y){float u=x*1.0f,v=y*1.0f;int row=(int)(y/2);float xx=Mf(x+(row&1)*1,2)-1,yy=Mf(y,2)-1;float d=Math.Max(Math.Abs(xx)*.87f+Math.Abs(yy)*.5f,Math.Abs(yy));float n=F(x,y,5,4,1800);float w=Sm(.95f,.65f,d);float[] k=Pal(I(0x8f8f90,0xb4b4b5,0xd4d4d5),.35f+w*.35f+(n-.5f)*.6f);Put(i,k,.2f+w*.5f,.82f-(n-.5f)*.15f);});relief=.8f;break;
    case 9:Each(delegate(int i,float x,float y){float s=F2(x,y,4,160,3,1900),n=F(x,y,4,5,1901);float[] k=Pal(I(0x8c9094,0xaeb2b6,0xd0d3d6),.5f+(s-.5f)*.8f+(n-.5f)*.4f);Put(i,k,.5f+(s-.5f)*.1f,.28f+(n-.5f)*.3f+(s-.5f)*.2f);});relief=.5f;break;
    case 10:{Em=new float[S*S];Each(delegate(int i,float x,float y){int row=(int)(y/16);float xx=Mf(x+(row&1)*10.6667f,64);int c=(int)(xx/21.3334f);float lx=xx-c*21.3334f,ly=y-row*16;float d=Round(Math.Min(lx,21.3334f-lx),Math.Min(ly,16-ly),1.2f);Stone(i,x,y,d,Hs(c,row,2001),.35f,1.6f,I(0x4f5148,0x6d6d5e,0x8b8874,0xa7a28a),0x23241d,.75f,2000);
        if(d>2.4f&&Hs(c,row,2002)>.35f){float gx=(lx-10.67f)/1.5f,gy=(ly-8)/1.5f;int ax=(int)Math.Floor(Math.Abs(gx)),ay=(int)Math.Floor(gy);if(Math.Abs(gx)<4&&Math.Abs(gy)<3.4f){float fx=Math.Abs(gx)-ax-.5f,fy=gy-ay-.5f;int sd=2010+(int)(Hs(c,row,2003)*999);bool on=Hs(ax,ay+20,sd)>.42f,rt=Hs(ax+1,ay+20,sd)>.42f,dn=Hs(ax,ay+21,sd)>.42f;float g=9;if(on){g=(float)Math.Sqrt(fx*fx+fy*fy);if(rt&&fx>0)g=Math.Min(g,Math.Abs(fy));if(dn&&fy>0)g=Math.Min(g,Math.Abs(fx));}if(g<.2f){H[i]-=.28f*Sm(.2f,.1f,g);R[i]*=.45f;G[i]*=.55f;B[i]*=.55f;Em[i]=Sm(.17f,.08f,g);}}}});relief=1.3f;break;}
    case 11:Hull(I(0x34383e,0x474c53,0x5a6068),8,.45f,.14f,.55f,.62f,2100,.4f);relief=1;break;
    case 13:Each(delegate(int i,float x,float y){int cx=(int)(x/2),cy=(int)(y/2);float a=Mf(x,2)-1,b=Mf(y,2)-1;bool o=((cx+cy)&3)<2;float w=o?1-a*a:1-b*b;float n=F(x,y,4,4,2300);float[] k=Pal(I(0x17191c,0x26292d,0x383c42),w*.7f+(n-.5f)*.4f);Put(i,k,.3f+w*.3f,.35f+(1-w)*.25f);});relief=.6f;break;
    }}
  static byte By(float v){return (byte)(C(v)*255+.5f);}
  // ---- keep one surface: three pictures (colour; normal, roughness, light; height, shade, wear) with all smaller sizes
  static float Li(float v){return (float)Math.Pow(v,2.2);} static float Ga(float v){return (float)Math.Pow(v,1/2.2);}
  void Keep(string dir){bool cut=CUTS.IndexOf(","+L+",")>=0;float D=S/512f;
    if(cut){float r=0,g=0,b=0,w=0;for(int i=0;i<S*S;i++)if(A[i]>.6f){r+=R[i];g+=G[i];b+=B[i];w++;}r/=w;g/=w;b/=w;for(int i=0;i<S*S;i++)if(A[i]<.02f){R[i]=r;G[i]=g;B[i]=b;H[i]=.3f;Q[i]=.8f;}}
    float[] so=(float[])H.Clone();Array.Sort(so);float lo=so[S*S/50],hi=so[S*S-1-S*S/50];if(hi-lo<.02f)hi=lo+.02f;
    // the finest grain, which the old small pictures could not hold
    if(!cut)for(int y=0;y<S;y++)for(int x=0;x<S;x++){int i=y*S+x;float u=(x+.5f)*K,v=(y+.5f)*K;float g=(P(u,v,128,7001+L)-.5f)*.6f+(P(u,v,256,7101+L)-.5f)*.4f;H[i]+=g*(hi-lo)*.085f;float m=1+g*.16f;R[i]*=m;G[i]*=m;B[i]*=m;Q[i]=C(Q[i]+g*.10f);}
    float[][] a=new float[11][];for(int k=0;k<11;k++)a[k]=new float[S*S];float cov=0;
    // wide middle of the height, for shade in the deep and wear on what stands out
    float[] wide=Blur(H,(int)(7*D)),near=Blur(H,(int)(2*D));
    for(int y=0;y<S;y++)for(int x=0;x<S;x++){int i=y*S+x,l=M(x-1,S),r=M(x+1,S),t=M(y-1,S)*S,d=M(y+1,S)*S,c=y*S;
      float dx=H[c+l]-H[c+r]+.5f*(H[t+l]-H[t+r]+H[d+l]-H[d+r]),dy=H[t+x]-H[d+x]+.5f*(H[t+l]-H[d+l]+H[t+r]-H[d+r]);dx*=2.6f*relief*D;dy*=2.6f*relief*D;float q=1/(float)Math.Sqrt(dx*dx+dy*dy+1);
      float ao=cut?1:1-C((wide[i]-H[i])*2.4f+(near[i]-H[i])*1.6f)*.75f;float part=1-(1-ao)*.35f; // most of the shade is left to the light, not painted on
      float al=cut?A[i]:1;for(int k=0;k<3;k++)a[k][i]=Li(C((k==0?R[i]:k==1?G[i]:B[i])*part))*Math.Max(al,.004f);a[3][i]=al;a[4][i]=dx*q;a[5][i]=dy*q;a[6][i]=C(Q[i])*C(Q[i]);a[7][i]=Glow(i);a[8][i]=C((H[i]-lo)/(hi-lo));a[9][i]=ao;a[10][i]=C(.5f+(H[i]-wide[i])*2.2f/(hi-lo+.15f)*.5f);if(al>.4f)cov++;}
    cov/=S*S;using(BinaryWriter wt=new BinaryWriter(File.Create(dir+"/"+PRE+L+".tex")),wn=new BinaryWriter(File.Create(dir+"/"+PRE+L+".nrm")),wh=new BinaryWriter(File.Create(dir+"/"+PRE+L+".hgt")))
    for(int s=S;s>=1;s/=2){float gain=1;if(cut&&s<S&&s>=4){float l2=1,h2=6;for(int q=0;q<14;q++){float g=(l2+h2)/2,c=0;for(int i=0;i<s*s;i++)if(a[3][i]*g>.4f)c++;if(c/(s*s)<cov)l2=g;else h2=g;}gain=(l2+h2)/2;}else if(cut&&s<4)gain=2;
      byte[] T=new byte[s*s*4],U=new byte[s*s*4],W=new byte[s*s*4];
      for(int i=0;i<s*s;i++){float al=Math.Max(a[3][i],.004f);for(int k=0;k<3;k++)T[i*4+k]=By(Ga(a[k][i]/al));T[i*4+3]=cut?By(a[3][i]*gain):(byte)255;float nx=a[4][i],ny=a[5][i];U[i*4]=By(nx*.5f+.5f);U[i*4+1]=By(ny*.5f+.5f);U[i*4+2]=By((float)Math.Sqrt(C(a[6][i])));U[i*4+3]=By(a[7][i]);W[i*4]=By(a[8][i]);W[i*4+1]=By(a[9][i]);W[i*4+2]=By(a[10][i]);W[i*4+3]=255;}
      wt.Write(T);wn.Write(U);wh.Write(W);int h=s/2;if(h<1)break;
      // where small bumps vanish in the distance the surface turns rougher, so it does not glitter
      float[] vr=new float[h*h];for(int y=0;y<h;y++)for(int x=0;x<h;x++){float mx=0,my=0,m2=0;for(int j=0;j<4;j++){int i=(y*2+j/2)*s+x*2+j%2;mx+=a[4][i];my+=a[5][i];m2+=a[4][i]*a[4][i]+a[5][i]*a[5][i];}mx/=4;my/=4;vr[y*h+x]=Math.Max(0,m2/4-mx*mx-my*my);}
      for(int k=0;k<11;k++){float[] b=new float[h*h];for(int y=0;y<h;y++)for(int x=0;x<h;x++)b[y*h+x]=(a[k][(y*2)*s+x*2]+a[k][(y*2)*s+x*2+1]+a[k][(y*2+1)*s+x*2]+a[k][(y*2+1)*s+x*2+1])/4;a[k]=b;}
      for(int i=0;i<h*h;i++)a[6][i]=C(a[6][i]+Math.Min(vr[i]*.5f,.18f));}}
  static float[] Blur(float[] s,int r){float[] t=new float[S*S],o=new float[S*S];for(int z=0;z<2;z++){for(int y=0;y<S;y++){float u=0;for(int x=-r;x<=r;x++)u+=s[y*S+M(x,S)];for(int x=0;x<S;x++){t[y*S+x]=u/(2*r+1);u+=s[y*S+M(x+r+1,S)]-s[y*S+M(x-r,S)];}}for(int x=0;x<S;x++){float u=0;for(int y=-r;y<=r;y++)u+=t[M(y,S)*S+x];for(int y=0;y<S;y++){o[y*S+x]=u/(2*r+1);u+=t[M(y+r+1,S)*S+x]-t[M(y-r,S)*S+x];}}s=o;if(z==0)o=new float[S*S];}return s;}
  public static void Go(string dir,string only){int[] ls=Array.ConvertAll(only.Split(','),int.Parse);
    Parallel.ForEach(ls,new ParallelOptions{MaxDegreeOfParallelism=5},delegate(int l){SciTex p=new SciTex();p.Run(l);p.Keep(dir);});Console.WriteLine("surfaces painted: "+ls.Length);}
}
