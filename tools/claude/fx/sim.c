// Explosión: gas con calor y hollín (advección, presión, flotación, vorticidad) + dibujo por rayos desde la cámara del juego.
// uso: sim semilla carpeta cuadros px
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <omp.h>
#define N 136
#define NY 112
#define SZ (N*NY*N)
#define I(x,y,z) ((size_t)(z)*N*NY+(size_t)(y)*N+(x))
typedef float F;
F *u,*v,*w,*T,*D,*G,*p,*q,*dv,*t1,*cx,*cy,*cz,*cm,*L,*A;
static F rn(){return rand()/(F)RAND_MAX;} static F rr(F a,F b){return a+(b-a)*rn();}
static inline F cl(F a,F b,F c){return a<b?b:(a>c?c:a);}
static inline F smp(const F*f,F x,F y,F z){ x=cl(x,0,N-1.001f);y=cl(y,0,NY-1.001f);z=cl(z,0,N-1.001f);int a=x,b=y,c=z;F s=x-a,t=y-b,r=z-c;size_t i=I(a,b,c);
 F e=f[i]+(f[i+1]-f[i])*s,g=f[i+N]+(f[i+N+1]-f[i+N])*s;size_t j=i+N*NY;F h=f[j]+(f[j+1]-f[j])*s,k=f[j+N]+(f[j+N+1]-f[j+N])*s;e+=(g-e)*t;h+=(k-h)*t;return e+(h-e)*r;}
static void adv(F**f,int mac){F*a=*f;
#pragma omp parallel for
 for(int z=0;z<N;z++)for(int y=0;y<NY;y++)for(int x=0;x<N;x++){size_t i=I(x,y,z);t1[i]=smp(a,x-u[i],y-v[i],z-w[i]);}
 if(mac){
#pragma omp parallel for
 for(int z=0;z<N;z++)for(int y=0;y<NY;y++)for(int x=0;x<N;x++){size_t i=I(x,y,z);F b=smp(t1,x+u[i],y+v[i],z+w[i]);F r=t1[i]+.5f*(a[i]-b);
  F X=cl(x-u[i],0,N-1.001f),Y=cl(y-v[i],0,NY-1.001f),Z=cl(z-w[i],0,N-1.001f);size_t j=I((int)X,(int)Y,(int)Z);F lo=1e9,hi=-1e9;
  for(int c=0;c<8;c++){F k=a[j+(c&1)+((c>>1)&1)*N+((c>>2)&1)*(size_t)(N*NY)];if(k<lo)lo=k;if(k>hi)hi=k;} q[i]=cl(r,lo,hi);}
 F*s=q;q=*f;*f=s;}else{F*s=t1;t1=*f;*f=s;}}
#define K 20
static F tb[3][K+1][K+1][K+1];static F QM=.20f,EXPA=2.6f;
static void remolino(F fu){for(int c=0;c<3;c++)for(int i=0;i<=K;i++)for(int j=0;j<=K;j++)for(int k=0;k<=K;k++)tb[c][i][j][k]=.55f*tb[c][i][j][k]+rr(-1,1);
#pragma omp parallel for
 for(int z=1;z<N-1;z++)for(int y=0;y<NY-1;y++)for(int x=1;x<N-1;x++){size_t i=I(x,y,z);F m=cl(T[i]*1.5f+D[i]*.5f+G[i],0,1);if(m<.01f)continue;
  F a=x*(K-.01f)/N,b=y*(K-.01f)/N,c=z*(K-.01f)/N;int A_=a,B_=b,C_=c;F s=a-A_,t=b-B_,r=c-C_;s=s*s*(3-2*s);t=t*t*(3-2*t);r=r*r*(3-2*r);F o[3];
  for(int k=0;k<3;k++){F e=0;for(int q=0;q<8;q++)e+=tb[k][A_+(q&1)][B_+((q>>1)&1)][C_+(q>>2)]*((q&1)?s:1-s)*((q>>1&1)?t:1-t)*((q>>2)?r:1-r);o[k]=e;}
  u[i]+=o[0]*fu*m;v[i]+=o[1]*fu*m*.8f;w[i]+=o[2]*fu*m;}}
static void paso(F vort,F flot,F frena,F enfria,F hollin){
#pragma omp parallel for
 for(int z=1;z<N-1;z++)for(int y=1;y<NY-1;y++)for(int x=1;x<N-1;x++){size_t i=I(x,y,z);size_t Z=N*NY;
  cx[i]=.5f*((w[i+N]-w[i-N])-(v[i+Z]-v[i-Z]));cy[i]=.5f*((u[i+Z]-u[i-Z])-(w[i+1]-w[i-1]));cz[i]=.5f*((v[i+1]-v[i-1])-(u[i+N]-u[i-N]));cm[i]=sqrtf(cx[i]*cx[i]+cy[i]*cy[i]+cz[i]*cz[i]);}
#pragma omp parallel for
 for(int z=2;z<N-2;z++)for(int y=2;y<NY-2;y++)for(int x=2;x<N-2;x++){size_t i=I(x,y,z);size_t Z=N*NY;
  F a=cm[i+1]-cm[i-1],b=cm[i+N]-cm[i-N],c=cm[i+Z]-cm[i-Z],l=1.f/(sqrtf(a*a+b*b+c*c)+1e-5f);a*=l;b*=l;c*=l;
  u[i]+=vort*(b*cz[i]-c*cy[i]);v[i]+=vort*(c*cx[i]-a*cz[i])+flot*T[i]-.004f*D[i];w[i]+=vort*(a*cy[i]-b*cx[i]);}
#pragma omp parallel for
 for(int z=1;z<N-1;z++)for(int y=0;y<NY-1;y++)for(int x=1;x<N-1;x++){size_t i=I(x,y,z);size_t Z=N*NY;F vb=y?v[i-N]:-v[i];
  F quema=G[i]>.02f?G[i]*QM:G[i];G[i]-=quema;T[i]=fminf(1.5f,T[i]+quema*1.25f);D[i]+=quema*hollin;
  dv[i]=.5f*((u[i+1]-u[i-1])+(v[i+N]-vb)+(w[i+Z]-w[i-Z]))-quema*EXPA;}
 for(int k=0;k<36;k++){
#pragma omp parallel for
  for(int z=1;z<N-1;z++)for(int y=0;y<NY-1;y++)for(int x=1+((z+y+k)&1);x<N-1;x+=2){size_t i=I(x,y,z);size_t Z=N*NY;F pb=y?p[i-N]:p[i];
   F r=(p[i+1]+p[i-1]+p[i+N]+pb+p[i+Z]+p[i-Z]-dv[i])/6.f;p[i]+=1.6f*(r-p[i]);}}
#pragma omp parallel for
 for(int z=1;z<N-1;z++)for(int y=0;y<NY-1;y++)for(int x=1;x<N-1;x++){size_t i=I(x,y,z);size_t Z=N*NY;F pb=y?p[i-N]:p[i];
  u[i]=(u[i]-.5f*(p[i+1]-p[i-1]))*frena;v[i]=(v[i]-.5f*(p[i+N]-pb))*frena;w[i]=(w[i]-.5f*(p[i+Z]-p[i-Z]))*frena;if(y==0&&v[i]<0)v[i]=0;}
 adv(&T,1);adv(&D,1);adv(&G,1);F*U=malloc(SZ*4),*V=malloc(SZ*4),*W=malloc(SZ*4);
#pragma omp parallel for
 for(int z=0;z<N;z++)for(int y=0;y<NY;y++)for(int x=0;x<N;x++){size_t i=I(x,y,z);F a=x-u[i],b=y-v[i],c=z-w[i];U[i]=smp(u,a,b,c);V[i]=smp(v,a,b,c);W[i]=smp(w,a,b,c);}
 memcpy(u,U,SZ*4);memcpy(v,V,SZ*4);memcpy(w,W,SZ*4);free(U);free(V);free(W);
#pragma omp parallel for
 for(size_t i=0;i<SZ;i++){F t=T[i];T[i]=t*(1-enfria*(1-.45f*cl(t,0,1)));D[i]*=.992f;}}
static void rampa(F t,F*c){ // rojo hondo -> naranja -> amarillo -> blanco
 static const F RP[7][4]={{0,0,0,0},{.16f,.10f,.004f,0},{.34f,.78f,.05f,.004f},{.55f,1.45f,.24f,.02f},{.80f,1.9f,.75f,.10f},{1.15f,2.2f,1.7f,.6f},{1.7f,2.6f,2.4f,1.7f}};
 t=cl(t,0,1.69f);int i=0;while(t>RP[i+1][0])i++;F s=(t-RP[i][0])/(RP[i+1][0]-RP[i][0]);for(int k=0;k<3;k++)c[k]=RP[i][k+1]+(RP[i+1][k+1]-RP[i][k+1])*s;}
static int POL=0;
static F ZM=.71f;
static void dibuja(const char*fn,int P){
 // sombra propia: luz desde arriba-izquierda; y resplandor del fuego sobre el humo (desenfoque barato)
 for(int y=NY-1;y>=0;y--){
#pragma omp parallel for
  for(int z=0;z<N;z++)for(int x=0;x<N;x++){size_t i=I(x,y,z);L[i]=y==NY-1?1:smp(L,x-.45f,y+1,z-.35f)*expf(-.16f*D[i]);}}
#pragma omp parallel for
 for(size_t i=0;i<SZ;i++)A[i]=T[i]>.2f?T[i]:0;
 for(int k=0;k<10;k++){
#pragma omp parallel for
  for(int z=1;z<N-1;z++)for(int y=1;y<NY-1;y++)for(int x=1;x<N-1;x++){size_t i=I(x,y,z);size_t Z=N*NY;t1[i]=(A[i]+A[i+1]+A[i-1]+A[i+N]+A[i-N]+A[i+Z]+A[i-Z])/7.f;}
  F*s=A;A=t1;t1=s;}
 F ca=cosf(52.7f*M_PI/180),sa=sinf(52.7f*M_PI/180);F*im=malloc(P*P*16);
#pragma omp parallel for schedule(dynamic,4)
 for(int j=0;j<P;j++)for(int i=0;i<P;i++){
  F a=((i+.5f)/P-.5f)*N*ZM,b=(.5f-(j+.5f)/P)*N*ZM; // pantalla; centro a 1/4 de alto
  F ox=N/2.f+a,oy=NY*.17f+b*ca,oz=N/2.f-b*sa;F dx=0,dy=-sa,dz=-ca; // mira hacia abajo y al frente
  F s0=(NY-oy)/sa; ox-=dx*s0;oy-=dy*s0;oz-=dz*s0;F tr=1,c[3]={0,0,0};
  F jt=fmodf(sinf(i*12.9898f+j*78.233f)*43758.5f,1);jt=fabsf(jt)*.5f;for(F s=jt;s<NY/sa+2&&tr>.01f;s+=.5f){F X=ox+dx*s,Y=oy+dy*s,Z=oz+dz*s;if(Y<0)break;if(X<1||X>N-2||Z<1||Z>N-2||Y>NY-2)continue;
   F t=smp(T,X,Y,Z),d=smp(D,X,Y,Z);if(t<.02f&&d<.01f)continue;F su=(d*.24f+cl(t,0,1)*.10f)*.5f;F ab=1-expf(-su);F e[3];rampa(t,e);F l=smp(L,X,Y,Z),g=smp(A,X,Y,Z);
   F hu[3]={.016f+.070f*l+g*.85f,.012f+.055f*l+g*.13f,.010f+.044f*l+g*.010f};F fu=cl((t-.12f)*4,0,1);if(POL){fu=0;F k=.20f+.95f*l;hu[0]=.50f*k;hu[1]=.345f*k;hu[2]=.225f*k;}
   for(int k=0;k<3;k++)c[k]+=tr*ab*(hu[k]*(1-fu*.8f)+e[k]*fu*1.15f);tr*=1-ab;}
  // orillas de la hoja limpias
  F bx=cl((.5f-fabsf((i+.5f)/P-.5f))*12,0,1),by=cl((.5f-fabsf((j+.5f)/P-.5f))*12,0,1),bb=bx*by;
  F*o=im+(j*P+i)*4;o[0]=c[0]*bb;o[1]=c[1]*bb;o[2]=c[2]*bb;o[3]=(1-tr)*bb;}
 FILE*f=fopen(fn,"wb");fwrite(im,16,P*P,f);fclose(f);free(im);}
int main(int n,char**a){int sem=atoi(a[1]),C=atoi(a[3]),P=atoi(a[4]);srand(sem*7919+13);F**L_[]={&u,&v,&w,&T,&D,&G,&p,&q,&dv,&t1,&cx,&cy,&cz,&cm,&L,&A};for(int i=0;i<16;i++)*L_[i]=calloc(SZ,4);
 if(n>5){POL=1;ZM=.60f; // nube de tierra: anillo bajo que se abre y se enrolla
  for(int k=0;k<34;k++){F th=2*M_PI*(k+rr(-.4f,.4f))/34,R=rr(3,13),el=rr(.05f,.75f);F X=N/2.f+cosf(th)*R,Y=rr(2,7),Z=N/2.f+sinf(th)*R,rad=rr(3.5f,7),sp=rr(7,20);
   for(int z=Z-9;z<=Z+9;z++)for(int y=0;y<=Y+9;y++)for(int x=X-9;x<=X+9;x++){F d=sqrtf((x-X)*(x-X)+(y-Y)*(y-Y)+(z-Z)*(z-Z))/rad;if(d>1)continue;size_t i=I(x,y,z);F q_=1-d*d;
    D[i]=fminf(2.4f,D[i]+q_*2.4f);u[i]+=q_*cosf(th)*cosf(el)*sp;v[i]+=q_*sinf(el)*sp*.7f;w[i]+=q_*sinf(th)*cosf(el)*sp;}}
  for(int f=0;f<C;f++){for(int k=0;k<3;k++){remolino(f<8?1.5f:.7f);paso(.95f,0,f<8?.968f:.975f,.05f,0);for(size_t i=0;i<SZ;i++){D[i]=fmaxf(0,D[i]*(1-.0010f*f)-.00012f*f);if(D[i]>.02f)v[i]+=.035f;}}
   char fn[256];sprintf(fn,"%s/%03d.raw",a[2],f);dibuja(fn,P);}
  return 0;}
 for(int k=0;k<40;k++){ // bolsas de combustible disparadas hacia afuera
  int chorro=k<15;F th=chorro?2*M_PI*(k+rr(-.35f,.35f))/15:rr(0,2*M_PI),el=chorro?rr(.12f,.75f):rr(.2f,1.5f),R=chorro?rr(8,13):rr(1,9);
  F X=N/2.f+cosf(th)*cosf(el)*R,Y=3+sinf(el)*R*.8f,Z=N/2.f+sinf(th)*cosf(el)*R,rad=chorro?rr(3,5.2f):rr(3.5f,6.5f),sp=chorro?rr(7,14):rr(2,6);
  for(int z=Z-9;z<=Z+9;z++)for(int y=0;y<=Y+9;y++)for(int x=X-9;x<=X+9;x++){F d=sqrtf((x-X)*(x-X)+(y-Y)*(y-Y)+(z-Z)*(z-Z))/rad;if(d>1)continue;size_t i=I(x,y,z);F q_=1-d*d;
   G[i]=fminf(1.6f,G[i]+q_*rr(.6f,1.3f));T[i]=fminf(1.3f,T[i]+q_*.9f);u[i]+=q_*cosf(th)*cosf(el)*sp;v[i]+=q_*(sinf(el)*sp*.7f+.3f);w[i]+=q_*sinf(th)*cosf(el)*sp;}}
 for(int f=0;f<C;f++){int sub=f<4?3:(f<14?3:3);for(int k=0;k<sub;k++){if(f<30)remolino(f<3?.8f:(f<10?.6f:.30f));paso(.66f,f<8?.03f:.09f,f<5?.965f:(f<12?.94f:.972f),f<4?.012f:.058f,1.35f);
   if(f>14)for(size_t i=0;i<SZ;i++){D[i]=fmaxf(0,D[i]*(1-.0014f*(f-14))-.0010f*(f-14)*.5f);if(D[i]>.02f)v[i]+=.05f;}}
  char fn[256];sprintf(fn,"%s/%03d.raw",a[2],f);dibuja(fn,P);}
 return 0;}
