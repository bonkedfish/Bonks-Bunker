/* laz14 - minimal LASzip reader for LAS 1.4 point format 6-8 with layered (v3) compression, written for D-196.
   Decodes only the XY, Z and classification layers. Usage: laz14 in.laz out.bin [minx miny maxx maxy]
   out.bin = header (char "PTS1", u64 n, double scale[3], offset[3]) + records {i32 x,y,z; u8 cls; u8 ret; u8 nret; u8 pad}.
   Reconstructed from the LASzip algorithm (Isenburg); no external libraries. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

typedef uint32_t U32; typedef int32_t I32; typedef uint8_t U8;
#define AC_MIN 0x01000000U
#define AC_MAX 0xFFFFFFFFU
#define BM_LS 13
#define BM_MAX (1u<<13)
#define DM_LS 15
#define DM_MAX (1u<<15)

typedef struct { const U8 *p, *end; U32 value, length; } Dec;
static U8 gb(Dec *d){ return d->p < d->end ? *d->p++ : 0; }
static void dinit(Dec *d, const U8 *p, size_t n){ d->p=p; d->end=p+n; d->value=((U32)gb(d)<<24)|((U32)gb(d)<<16)|((U32)gb(d)<<8)|gb(d); d->length=AC_MAX; }
static void renorm(Dec *d){ do { d->value=(d->value<<8)|gb(d); } while((d->length<<=8) < AC_MIN); }

typedef struct { U32 b0prob, b0count, bcount, cycle, until; } BitM;
static void bit_init(BitM *m){ m->b0count=1; m->bcount=2; m->b0prob=1u<<(BM_LS-1); m->cycle=m->until=4; }
static void bit_update(BitM *m){
  if((m->bcount+=m->cycle)>BM_MAX){ m->bcount=(m->bcount+1)>>1; m->b0count=(m->b0count+1)>>1; if(m->b0count==m->bcount) ++m->bcount; }
  U32 scale=0x80000000U/m->bcount; m->b0prob=(m->b0count*scale)>>(31-BM_LS);
  m->cycle=(5*m->cycle)>>2; if(m->cycle>64) m->cycle=64; m->until=m->cycle; }
static U32 dbit(Dec *d, BitM *m){
  U32 x=m->b0prob*(d->length>>BM_LS), s;
  if(d->value<x){ s=0; d->length=x; ++m->b0count; } else { s=1; d->value-=x; d->length-=x; }
  if(d->length<AC_MIN) renorm(d);
  if(--m->until==0) bit_update(m);
  return s; }

typedef struct { U32 *dist, *cnt, *table; U32 symbols, last, total, cycle, until, tsize, tshift; } SymM;
static void sym_update(SymM *m){
  if((m->total+=m->cycle)>DM_MAX){ m->total=0; for(U32 n=0;n<m->symbols;n++) m->total+=(m->cnt[n]=(m->cnt[n]+1)>>1); }
  U32 sum=0,s=0,scale=0x80000000U/m->total;
  if(m->tsize==0){ for(U32 k=0;k<m->symbols;k++){ m->dist[k]=(scale*sum)>>(31-DM_LS); sum+=m->cnt[k]; } }
  else { for(U32 k=0;k<m->symbols;k++){ m->dist[k]=(scale*sum)>>(31-DM_LS); sum+=m->cnt[k]; U32 w=m->dist[k]>>m->tshift; while(s<w) m->table[++s]=k-1; }
    m->table[0]=0; while(s<=m->tsize) m->table[++s]=m->symbols-1; }
  m->cycle=(5*m->cycle)>>2; U32 mx=(m->symbols+6)<<3; if(m->cycle>mx) m->cycle=mx; m->until=m->cycle; }
static SymM *sym_new(U32 symbols){
  SymM *m=calloc(1,sizeof(SymM)); m->symbols=symbols; m->last=symbols-1;
  if(symbols>16){ U32 tb=3; while(symbols>(1u<<(tb+2))) ++tb; m->tsize=1u<<tb; m->tshift=DM_LS-tb;
    m->dist=calloc(2*symbols+m->tsize+2,4); m->table=m->dist+2*symbols; }
  else { m->dist=calloc(2*symbols,4); }
  m->cnt=m->dist+symbols; m->total=0; m->cycle=symbols;
  for(U32 k=0;k<symbols;k++) m->cnt[k]=1;
  sym_update(m); m->until=m->cycle=(symbols+6)>>1; return m; }
static void sym_free(SymM *m){ if(m){ free(m->dist); free(m);} }
static U32 dsym(Dec *d, SymM *m){
  U32 n,s,x,y=d->length;
  if(m->table){
    U32 dv=d->value/(d->length>>=DM_LS); U32 t=dv>>m->tshift;
    s=m->table[t]; n=m->table[t+1]+1;
    while(n>s+1){ U32 k=(s+n)>>1; if(m->dist[k]>dv) n=k; else s=k; }
    x=m->dist[s]*d->length; if(s!=m->last) y=m->dist[s+1]*d->length;
  } else {
    x=s=0; d->length>>=DM_LS; U32 k=(n=m->symbols)>>1;
    do { U32 z=d->length*m->dist[k]; if(z>d->value){ n=k; y=z; } else { s=k; x=z; } } while((k=(s+n)>>1)!=s);
  }
  d->value-=x; d->length=y-x; if(d->length<AC_MIN) renorm(d);
  ++m->cnt[s]; if(--m->until==0) sym_update(m); return s; }
static U32 dbits(Dec *d, U32 bits){
  if(bits>19){ U32 lo=d->value/(d->length>>=16); d->value-=d->length*lo; if(d->length<AC_MIN) renorm(d);
    U32 hi=dbits(d,bits-16); return (hi<<16)|lo; }
  U32 s=d->value/(d->length>>=bits); d->value-=d->length*s; if(d->length<AC_MIN) renorm(d); return s; }

/* IntegerCompressor */
typedef struct { Dec *d; U32 bits, contexts, bits_high, corr_bits, corr_range; I32 corr_min; SymM **mbits; BitM b0; SymM **corr; U32 k; } IC;
static IC *ic_new(Dec *d, U32 bits, U32 contexts){
  IC *c=calloc(1,sizeof(IC)); c->d=d; c->bits=bits; c->contexts=contexts; c->bits_high=8;
  if(bits && bits<32){ c->corr_bits=bits; c->corr_range=1u<<bits; c->corr_min=-(I32)(c->corr_range/2); }
  else { c->corr_bits=32; c->corr_range=0; c->corr_min=INT32_MIN; }
  c->mbits=calloc(contexts,sizeof(SymM*)); for(U32 i=0;i<contexts;i++) c->mbits[i]=sym_new(c->corr_bits+1);
  bit_init(&c->b0); c->corr=calloc(c->corr_bits+1,sizeof(SymM*));
  for(U32 i=1;i<=c->corr_bits;i++) c->corr[i]=sym_new(i<=c->bits_high ? (1u<<i) : (1u<<c->bits_high));
  return c; }
static void ic_free(IC *c){ if(!c) return; for(U32 i=0;i<c->contexts;i++) sym_free(c->mbits[i]); for(U32 i=1;i<=c->corr_bits;i++) sym_free(c->corr[i]); free(c->mbits); free(c->corr); free(c); }
static I32 ic_dec(IC *c, I32 pred, U32 ctx){
  Dec *d=c->d; I32 cr; U32 k=dsym(d,c->mbits[ctx]); c->k=k;
  if(k){ if(k<32){ if(k<=c->bits_high){ cr=(I32)dsym(d,c->corr[k]); }
        else { U32 k1=k-c->bits_high; cr=(I32)dsym(d,c->corr[k]); I32 c1=(I32)dbits(d,k1); cr=(cr<<k1)|c1; }
        if(cr>=(1<<(k-1))) cr+=1; else cr-=((1<<k)-1); }
      else cr=c->corr_min; }
  else cr=(I32)dbit(d,&c->b0);
  I32 real=(I32)((U32)pred+(U32)cr);
  if(c->corr_range){ if(real<0) real+=c->corr_range; else if((U32)real>=c->corr_range) real-=c->corr_range; }
  return real; }

typedef struct { I32 v[5]; int high; } Med5;
static void med_init(Med5 *m){ memset(m,0,sizeof(*m)); m->high=1; }
static void med_add(Med5 *m, I32 v){ I32 *a=m->v;
  if(m->high){ if(v<a[2]){ a[4]=a[3]; a[3]=a[2]; if(v<a[0]){ a[2]=a[1]; a[1]=a[0]; a[0]=v; } else if(v<a[1]){ a[2]=a[1]; a[1]=v; } else a[2]=v; }
    else { if(v<a[3]){ a[4]=a[3]; a[3]=v; } else a[4]=v; m->high=0; } }
  else { if(a[2]<v){ a[0]=a[1]; a[1]=a[2]; if(a[4]<v){ a[2]=a[3]; a[3]=a[4]; a[4]=v; } else if(a[3]<v){ a[2]=a[3]; a[3]=v; } else a[2]=v; }
    else { if(a[1]<v){ a[0]=a[1]; a[1]=v; } else a[0]=v; m->high=1; } } }

static const U8 MAP6[16][16]={
 {0,1,2,3,4,5,3,4,4,5,5,5,5,5,5,5},{1,0,1,3,4,5,3,4,4,5,5,5,5,5,5,5},{2,1,2,4,4,5,4,4,4,5,5,5,5,5,5,5},
 {3,3,4,5,4,5,4,4,4,5,5,5,5,5,5,5},{4,4,4,4,5,5,5,4,4,5,5,5,5,5,5,5},{5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},
 {3,3,4,4,5,5,5,4,4,5,5,5,5,5,5,5},{4,4,4,4,4,5,4,5,4,5,5,5,5,5,5,5},{4,4,4,4,4,5,4,4,5,5,5,5,5,5,5,5},
 {5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},{5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},{5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},
 {5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},{5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},{5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5},
 {5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5}};
static U8 lvl8(int n,int r){ int v=n>r?n-r:r-n; return v>7?7:v; }

typedef struct { I32 x,y,z; U8 r,n,cls,ch,gpschg; } Pt;
typedef struct {
  int used; SymM *changed[8], *chan, *nret[16], *rnum[16], *rgps, *cls[64];
  IC *dx,*dy,*dz; Med5 mx[12], my[12]; I32 lastz[8]; Pt last; } Ctx;

static Dec dXY, dZ, dC; static int haveZ, haveC; static Ctx ctx[4]; static int cur;
static void ctx_free(Ctx *c){ if(!c->used) return; for(int i=0;i<8;i++) sym_free(c->changed[i]); sym_free(c->chan);
  for(int i=0;i<16;i++){ sym_free(c->nret[i]); sym_free(c->rnum[i]); } sym_free(c->rgps); for(int i=0;i<64;i++) sym_free(c->cls[i]);
  ic_free(c->dx); ic_free(c->dy); ic_free(c->dz); memset(c,0,sizeof(*c)); }
static void ctx_init(int c, const Pt *p){
  Ctx *t=&ctx[c]; ctx_free(t); t->used=1;
  for(int i=0;i<8;i++) t->changed[i]=sym_new(128);
  t->chan=sym_new(3); t->rgps=sym_new(13);
  t->dx=ic_new(&dXY,32,2); t->dy=ic_new(&dXY,32,22); t->dz=ic_new(&dZ,32,20);
  for(int i=0;i<12;i++){ med_init(&t->mx[i]); med_init(&t->my[i]); }
  for(int i=0;i<8;i++) t->lastz[i]=p->z;
  t->last=*p; t->last.gpschg=0; }

static U32 rd32(const U8 *p){ return p[0]|(p[1]<<8)|(p[2]<<16)|((U32)p[3]<<24); }
static uint64_t rd64(const U8 *p){ return (uint64_t)rd32(p)|((uint64_t)rd32(p+4)<<32); }
static double rdd(const U8 *p){ double v; memcpy(&v,p,8); return v; }

int main(int argc, char **argv){
  if(argc<3){ fprintf(stderr,"usage\n"); return 1; }
  FILE *f=fopen(argv[1],"rb"); fseek(f,0,SEEK_END); long sz=ftell(f); fseek(f,0,SEEK_SET);
  U8 *buf=malloc(sz); if(fread(buf,1,sz,f)!=(size_t)sz){ fprintf(stderr,"read\n"); return 1;} fclose(f);
  int vmaj=buf[24], vmin=buf[25]; U32 hsize=buf[94]|(buf[95]<<8); U32 offpts=rd32(buf+96); U32 nvlr=rd32(buf+100);
  int pdrf=buf[104]&0x3F; int reclen=buf[105]|(buf[106]<<8);
  double sc[3]={rdd(buf+131),rdd(buf+139),rdd(buf+147)}, of[3]={rdd(buf+155),rdd(buf+163),rdd(buf+171)};
  uint64_t npts = (vmin>=4) ? rd64(buf+247) : rd32(buf+107);
  fprintf(stderr,"LAS %d.%d pdrf %d reclen %d points %llu header %u vlrs %u\n",vmaj,vmin,pdrf,reclen,(unsigned long long)npts,hsize,nvlr);
  fprintf(stderr,"scale %g %g %g offset %f %f %f\n",sc[0],sc[1],sc[2],of[0],of[1],of[2]);
  U32 compressor=0, chunk_size=0; int nitems=0; int itype[16], isize[16], iver[16];
  size_t p=hsize;
  for(U32 v=0;v<nvlr;v++){ char uid[17]={0}; memcpy(uid,buf+p+2,16); int rid=buf[p+18]|(buf[p+19]<<8); int len=buf[p+20]|(buf[p+21]<<8);
    char desc[33]={0}; memcpy(desc,buf+p+22,32);
    fprintf(stderr,"VLR '%s' %d len %d '%s'\n",uid,rid,len,desc);
    if(!strcmp(uid,"laszip encoded") && rid==22204){ const U8 *q=buf+p+54; compressor=q[0]|(q[1]<<8); chunk_size=rd32(q+12);
      nitems=q[32]|(q[33]<<8); for(int i=0;i<nitems;i++){ itype[i]=q[34+i*6]|(q[35+i*6]<<8); isize[i]=q[36+i*6]|(q[37+i*6]<<8); iver[i]=q[38+i*6]|(q[39+i*6]<<8); }
      fprintf(stderr,"laszip compressor %u chunk %u items %d:",compressor,chunk_size,nitems); for(int i=0;i<nitems;i++) fprintf(stderr," t%d s%d v%d",itype[i],isize[i],iver[i]); fprintf(stderr,"\n"); }
    if(!strcmp(uid,"LASF_Projection")){ if(rid==2112){ fprintf(stderr,"WKT: %.*s\n",len>400?400:len,(const char*)buf+p+54);} }
    p+=54+len; }
  if(compressor!=3 || itype[0]!=10){ fprintf(stderr,"only layered point14 supported\n"); return 2; }
  int nlayers=9; for(int i=1;i<nitems;i++) nlayers += (itype[i]==14)? isize[i] : 1;
  double bb[4]={-1e18,-1e18,1e18,1e18}; if(argc>=7){ for(int i=0;i<4;i++) bb[i]=atof(argv[3+i]); }
  I32 bx0=(I32)((bb[0]-of[0])/sc[0]), by0=(I32)((bb[1]-of[1])/sc[1]), bx1=(I32)((bb[2]-of[0])/sc[0]), by1=(I32)((bb[3]-of[1])/sc[1]);
  if(argc<7){ bx0=INT32_MIN; by0=INT32_MIN; bx1=INT32_MAX; by1=INT32_MAX; }
  FILE *o=fopen(argv[2],"wb"); uint64_t kept=0; fwrite("PTS1",1,4,o); fwrite(&kept,8,1,o); fwrite(sc,8,3,o); fwrite(of,8,3,o);
  const U8 *c=buf+offpts+8; uint64_t done=0; long chunks=0; I32 zmin=INT32_MAX,zmax=INT32_MIN; long clsh[256]={0};
  while(done<npts && c<buf+sz){
    const U8 *raw=c; int rawlen=0; for(int i=0;i<nitems;i++) rawlen+=isize[i];
    Pt first; first.x=(I32)rd32(raw); first.y=(I32)rd32(raw+4); first.z=(I32)rd32(raw+8);
    first.r=raw[14]&15; first.n=raw[14]>>4; first.ch=(raw[15]>>4)&3; first.cls=raw[16]; first.gpschg=0;
    c+=rawlen; U32 count=rd32(c); c+=4; U32 ls[64]; for(int i=0;i<nlayers;i++){ ls[i]=rd32(c); c+=4; }
    const U8 *lp=c; const U8 *lay[64]; for(int i=0;i<nlayers;i++){ lay[i]=lp; lp+=ls[i]; }
    dinit(&dXY,lay[0],ls[0]); haveZ=ls[1]>0; if(haveZ) dinit(&dZ,lay[1],ls[1]); haveC=ls[2]>0; if(haveC) dinit(&dC,lay[2],ls[2]);
    for(int i=0;i<4;i++) ctx_free(&ctx[i]);
    cur=first.ch; ctx_init(cur,&first);
    for(U32 i=0;i<count;i++){
      Pt pt;
      if(i==0) pt=first;
      else {
        Ctx *t=&ctx[cur]; Pt *L=&t->last;
        U32 lpr=(L->r==1?1:0)+(L->r>=L->n?2:0)+(L->gpschg?4:0);
        U32 cv=dsym(&dXY,t->changed[lpr]);
        if(cv&(1<<6)){ U32 diff=dsym(&dXY,t->chan); int nc=(cur+diff+1)%4;
          if(!ctx[nc].used) ctx_init(nc,L);
          cur=nc; t=&ctx[cur]; L=&t->last; L->ch=nc; }
        int gpschg=(cv>>4)&1;
        int lastn=L->n, lastr=L->r, n, r;
        if(cv&(1<<2)){ if(!t->nret[lastn]) t->nret[lastn]=sym_new(16); n=dsym(&dXY,t->nret[lastn]); L->n=n; } else n=lastn;
        if((cv&3)==0) r=lastr; else if((cv&3)==1) r=(lastr+1)%16; else if((cv&3)==2) r=(lastr+15)%16;
        else { if(gpschg){ if(!t->rnum[lastr]) t->rnum[lastr]=sym_new(16); r=dsym(&dXY,t->rnum[lastr]); }
               else { U32 s=dsym(&dXY,t->rgps); r=(lastr+s+2)%16; } }
        L->r=r;
        int m=MAP6[n][r], l=lvl8(n,r);
        if(r>=1 && r<=n) m = n==1?0 : n==2?(r==1?1:2) : (r==1?3:(r==n?5:4));  /* single / first of 2 / last of 2 / first / middle / last (verified on 3DEP tiles) */ int cpr=(r==1?2:0)+(r>=n?1:0);
        int mi=(m<<1)|gpschg;
        I32 med=t->mx[mi].v[2]; I32 dx=ic_dec(t->dx,med,n==1); L->x+=dx; med_add(&t->mx[mi],dx);
        med=t->my[mi].v[2]; U32 kb=t->dx->k; I32 dy=ic_dec(t->dy,med,(n==1)+(kb<20?(kb&~1u):20)); L->y+=dy; med_add(&t->my[mi],dy);
        if(haveZ){ kb=(t->dx->k+t->dy->k)/2; L->z=ic_dec(t->dz,t->lastz[l],(n==1)+(kb<18?(kb&~1u):18)); t->lastz[l]=L->z; }
        if(haveC){ int ccc=((L->cls&0x1F)<<1)+(cpr==3?1:0); if(!t->cls[ccc]) t->cls[ccc]=sym_new(256); L->cls=dsym(&dC,t->cls[ccc]); }
        L->gpschg=gpschg; pt=*L;
      }
      clsh[pt.cls]++; if(pt.z<zmin) zmin=pt.z; if(pt.z>zmax) zmax=pt.z;
      if(pt.x>=bx0 && pt.x<=bx1 && pt.y>=by0 && pt.y<=by1){ I32 rec[3]={pt.x,pt.y,pt.z}; U8 e[4]={pt.cls,pt.r,pt.n,0}; fwrite(rec,4,3,o); fwrite(e,1,4,o); kept++; }
    }
    done+=count; chunks++; c=lp;
  }
  fseek(o,4,SEEK_SET); fwrite(&kept,8,1,o); fclose(o);
  fprintf(stderr,"decoded %llu points in %ld chunks, kept %llu, z %.2f..%.2f\nclasses:",(unsigned long long)done,chunks,(unsigned long long)kept,zmin*sc[2]+of[2],zmax*sc[2]+of[2]);
  for(int i=0;i<256;i++) if(clsh[i]) fprintf(stderr," %d:%ld",i,clsh[i]); fprintf(stderr,"\n");
  return 0; }
