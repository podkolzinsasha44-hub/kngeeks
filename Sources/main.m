#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>
#define W 960.0
#define H 440.0
#define PI 3.141592653589793
#define MAXE 48
#define MAXB 96
#define MAXP 140
typedef struct {double x,y,hp; int kind,active;} Enemy;
typedef struct {double x,y,vx,vy,life; int active;} Bullet;
typedef struct {double x,y,vx,vy,life; int active;} Particle;
static double clamp(double x,double a,double b){return fmax(a,fmin(b,x));}
static double rand01(void){return arc4random_uniform(100000)/100000.0;}
static double dist(double x,double y){return hypot(x,y);}
static void rect(CGContextRef c,double x,double y,double w,double h,double r,double g,double b,double a){CGContextSetRGBFillColor(c,r,g,b,a);CGContextFillRect(c,CGRectMake(x,y,w,h));}
static void circle(CGContextRef c,double x,double y,double radius,double r,double g,double b,double a){CGContextSetRGBFillColor(c,r,g,b,a);CGContextFillEllipseInRect(c,CGRectMake(x-radius,y-radius,2*radius,2*radius));}
static void ring(CGContextRef c,double x,double y,double radius,double r,double g,double b,double a,double width){CGContextSetRGBStrokeColor(c,r,g,b,a);CGContextSetLineWidth(c,width);CGContextStrokeEllipseInRect(c,CGRectMake(x-radius,y-radius,2*radius,2*radius));}
static void line(CGContextRef c,double x,double y,double a,double b,double r,double g,double bl,double alpha,double width){CGContextSetRGBStrokeColor(c,r,g,bl,alpha);CGContextSetLineWidth(c,width);CGContextMoveToPoint(c,x,y);CGContextAddLineToPoint(c,a,b);CGContextStrokePath(c);}
static void label(NSString*s,double x,double y,double w,double h,double size,BOOL bold,double r,double g,double b){[s drawInRect:CGRectMake(x,y,w,h) withAttributes:@{NSFontAttributeName:bold?[UIFont boldSystemFontOfSize:size]:[UIFont systemFontOfSize:size],NSForegroundColorAttributeName:[UIColor colorWithRed:r green:g blue:b alpha:1]}];}
@interface RiftView:UIView {
 Enemy enemies[MAXE]; Bullet bullets[MAXB]; Particle particles[MAXP];
 double px,py,angle,health,clock,spawn,shot,invul,dash,flash,last,elapsed;
 double jx,jy; int score,best,wave,kills,state; BOOL firing;
 UITouch *moveTouch,*fireTouch; CADisplayLink *link; UIImpactFeedbackGenerator *feedback;
}
@end
@implementation RiftView
-(instancetype)initWithFrame:(CGRect)frame {self=[super initWithFrame:frame];if(self){self.multipleTouchEnabled=YES;self.opaque=YES;state=0;best=(int)[[NSUserDefaults standardUserDefaults] integerForKey:@"rift.best"];feedback=[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];link=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];link.preferredFramesPerSecond=60;[link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];}return self;}
-(void)reset {for(int i=0;i<MAXE;i++)enemies[i].active=0;for(int i=0;i<MAXB;i++)bullets[i].active=0;for(int i=0;i<MAXP;i++)particles[i].active=0;px=480;py=220;angle=0;health=100;clock=0;spawn=.1;shot=0;invul=0;dash=0;flash=0;score=0;wave=1;kills=0;jx=jy=0;firing=NO;moveTouch=nil;fireTouch=nil;state=1;}
-(void)burstX:(double)x y:(double)y count:(int)count {for(int n=0;n<count;n++){for(int i=0;i<MAXP;i++)if(!particles[i].active){double a=rand01()*PI*2,s=35+rand01()*160;particles[i]=(Particle){x,y,cos(a)*s,sin(a)*s,.3+rand01()*.35,1};break;}}}
-(void)spawnEnemy {for(int i=0;i<MAXE;i++)if(!enemies[i].active){int side=arc4random_uniform(4),kind=(wave>2&&rand01()<.2)?2:(wave>1&&rand01()<.35?1:0);double x=150+rand01()*660,y=80+rand01()*280;if(side==0)x=125;if(side==1)x=835;if(side==2)y=65;if(side==3)y=365;enemies[i]=(Enemy){x,y,kind==2?3:1,kind,1};break;}}
-(void)shoot {double a=angle,nearest=1e9;for(int i=0;i<MAXE;i++)if(enemies[i].active){double d=dist(enemies[i].x-px,enemies[i].y-py);if(d<nearest){nearest=d;a=atan2(enemies[i].y-py,enemies[i].x-px);}}angle=a;for(int i=0;i<MAXB;i++)if(!bullets[i].active){bullets[i]=(Bullet){px+cos(a)*20,py+sin(a)*20,cos(a)*590,sin(a)*590,1.15,1};break;}shot=.14;}
-(void)tick:(CADisplayLink*)sender {double dt=last?clamp(sender.timestamp-last,0,.033):.016;last=sender.timestamp;elapsed+=dt;if(state==1){clock+=dt;wave=1+(int)(clock/18);spawn-=dt;shot-=dt;invul-=dt;dash-=dt;flash-=dt;double speed=220*(dash>2.65?2.6:1);px=clamp(px+jx*speed*dt,110,850);py=clamp(py+jy*speed*dt,57,382);if(dist(jx,jy)>.12&&!firing)angle=atan2(jy,jx);if(spawn<=0){[self spawnEnemy];spawn=fmax(.28,1.15-wave*.105);}if(firing&&shot<=0)[self shoot];for(int i=0;i<MAXE;i++){Enemy*e=&enemies[i];if(!e->active)continue;double dx=px-e->x,dy=py-e->y,d=fmax(1,dist(dx,dy));double s=(e->kind==1?112:e->kind==2?49:72)+wave*4;e->x+=dx/d*s*dt;e->y+=dy/d*s*dt;if(d<(e->kind==2?31:23)&&invul<=0&&dash<2.65){health-=e->kind==2?24:14;invul=.8;flash=.2;[feedback impactOccurred];[self burstX:px y:py count:14];e->x-=dx/d*38;e->y-=dy/d*38;if(health<=0){health=0;state=3;if(score>best){best=score;[[NSUserDefaults standardUserDefaults] setInteger:best forKey:@"rift.best"];}break;}}}
 for(int i=0;i<MAXB;i++){Bullet*b=&bullets[i];if(!b->active)continue;b->x+=b->vx*dt;b->y+=b->vy*dt;b->life-=dt;if(b->life<=0||b->x<90||b->x>870||b->y<45||b->y>395){b->active=0;continue;}for(int k=0;k<MAXE;k++){Enemy*e=&enemies[k];if(e->active&&dist(b->x-e->x,b->y-e->y)<(e->kind==2?20:13)){b->active=0;e->hp--;[self burstX:b->x y:b->y count:5];if(e->hp<=0){e->active=0;score+=e->kind==2?300:e->kind==1?150:100;kills++;[self burstX:e->x y:e->y count:15];if(kills%12==0)health=fmin(100,health+13);}break;}}}
 for(int i=0;i<MAXP;i++){Particle*p=&particles[i];if(!p->active)continue;p->x+=p->vx*dt;p->y+=p->vy*dt;p->life-=dt;if(p->life<=0)p->active=0;}}
 [self setNeedsDisplay];}
-(CGPoint)logical:(UITouch*)t {CGPoint p=[t locationInView:self];CGRect b=UIEdgeInsetsInsetRect(self.bounds,self.safeAreaInsets);double s=fmin(b.size.width/W,b.size.height/H);if(s<=0)return CGPointZero;return CGPointMake((p.x-b.origin.x-(b.size.width-W*s)/2)/s,(p.y-b.origin.y-(b.size.height-H*s)/2)/s);}
-(void)updateJoystickAtPoint:(CGPoint)p {double x=p.x-112,y=p.y-330,d=fmax(1,dist(x,y));double mag=fmin(1,d/48);jx=x/d*mag;jy=y/d*mag;}
-(void)touchesBegan:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {for(UITouch*t in touches){CGPoint p=[self logical:t];if(state!=1){if(p.x>278&&p.x<682&&p.y>249&&p.y<307){if(state==2){state=1;}else [self reset];}continue;}if(p.x>850&&p.y<80){state=2;firing=NO;jx=jy=0;moveTouch=nil;fireTouch=nil;continue;}if(p.x<270&&p.y>180&&!moveTouch){moveTouch=t;[self updateJoystickAtPoint:p];}else if(p.x>700&&p.y>245){if(p.x<825&&p.y>315&&dash<=0){dash=3;[feedback impactOccurred];[self burstX:px y:py count:12];}else if(p.x>=825&&!fireTouch){fireTouch=t;firing=YES;}}}}
-(void)touchesMoved:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {for(UITouch*t in touches)if(t==moveTouch)[self updateJoystickAtPoint:[self logical:t]];}
-(void)touchesEnded:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {for(UITouch*t in touches){if(t==moveTouch){moveTouch=nil;jx=jy=0;}if(t==fireTouch){fireTouch=nil;firing=NO;}}}
-(void)touchesCancelled:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {[self touchesEnded:touches withEvent:event];}
-(void)drawRect:(CGRect)dirty {CGContextRef c=UIGraphicsGetCurrentContext();CGRect full=self.bounds;rect(c,0,0,full.size.width,full.size.height,.025,.045,.075,1);CGRect b=UIEdgeInsetsInsetRect(full,self.safeAreaInsets);double s=fmin(b.size.width/W,b.size.height/H);if(s<=0)return;CGContextSaveGState(c);CGContextTranslateCTM(c,b.origin.x+(b.size.width-W*s)/2,b.origin.y+(b.size.height-H*s)/2);CGContextScaleCTM(c,s,s);rect(c,0,0,W,H,.025,.045,.075,1);
 for(int i=0;i<26;i++){double x=24+i*37;line(c,x,0,x,H,.13,.35,.47,.23,1);}for(int i=0;i<13;i++){double y=i*37;line(c,0,y,W,y,.13,.35,.47,.23,1);}rect(c,94,50,772,345,.035,.085,.12,.67);for(int i=0;i<11;i++){double x=110+i*74;line(c,x,50,x,395,.14,.53,.58,.12,1);}for(int i=0;i<6;i++)line(c,94,50+i*69,866,50+i*69,.14,.53,.58,.12,1);line(c,94,50,866,50,.19,.68,.74,.5,2);line(c,94,395,866,395,.19,.68,.74,.5,2);line(c,94,50,94,395,.19,.68,.74,.5,2);line(c,866,50,866,395,.19,.68,.74,.5,2);
 if(state!=0){for(int i=0;i<MAXP;i++){Particle*p=&particles[i];if(p->active)circle(c,p->x,p->y,2.4,.4,1,.86,clamp(p->life*2,0,1));}for(int i=0;i<MAXE;i++){Enemy*e=&enemies[i];if(!e->active)continue;double r=e->kind==2?19:12;circle(c,e->x,e->y,r+7,1,.16,.37,.11);ring(c,e->x,e->y,r+2,1,.18,.38,.7,1);circle(c,e->x,e->y,r,e->kind==2?1:.94,e->kind==1?.47:.15,e->kind==1?.18:.38,1);circle(c,e->x,e->y,4,.12,.045,.12,1);}for(int i=0;i<MAXB;i++){Bullet*p=&bullets[i];if(p->active){line(c,p->x-p->vx*.024,p->y-p->vy*.024,p->x,p->y,.22,1,.8,.55,4);circle(c,p->x,p->y,3,.8,1,.9,1);}}if(invul<=0||sin(elapsed*30)>0){circle(c,px,py,26,.1,.9,.9,.12);ring(c,px,py,18,.26,1,.91,.65,2);CGContextSetRGBFillColor(c,.35,1,.87,1);CGContextMoveToPoint(c,px+cos(angle)*22,py+sin(angle)*22);CGContextAddLineToPoint(c,px+cos(angle+2.35)*15,py+sin(angle+2.35)*15);CGContextAddLineToPoint(c,px+cos(angle-2.35)*15,py+sin(angle-2.35)*15);CGContextClosePath(c);CGContextFillPath(c);}if(flash>0)rect(c,0,0,W,H,1,.1,.2,flash*.6);
 label(@"NEON RIFT",32,12,160,29,20,YES,.36,1,.88);label([NSString stringWithFormat:@"WAVE %02d",wave],220,13,135,25,18,YES,1,1,1);label([NSString stringWithFormat:@"%06d",score],411,9,180,30,25,YES,.95,1,1);label(@"SHIELD",640,9,90,18,12,YES,.62,.8,.87);rect(c,640,28,150,8,.13,.2,.26,1);rect(c,640,28,150*health/100,8,.3,1,.8,1);circle(c,900,31,21,.11,.22,.29,.95);rect(c,894,22,4,18,.8,1,1,1);rect(c,903,22,4,18,.8,1,1,1);
 ring(c,112,330,55,.35,.8,.9,.56,2);circle(c,112,330,55,.08,.19,.28,.74);circle(c,112+jx*42,330+jy*42,22,.31,.89,.86,.75);label(@"MOVE",88,394,80,22,13,YES,.65,.82,.87);
 circle(c,877,330,49,.16,.4,.46,.88);ring(c,877,330,49,.35,1,.87,.8,2);label(@"FIRE",855,321,55,26,17,YES,.8,1,.94);circle(c,779,367,28,.12,.23,.33,.95);ring(c,779,367,28,.48,.75,1,.7,1.4);label(dash>0?[NSString stringWithFormat:@"%.1f",dash]:@"DASH",758,359,51,21,12,YES,.74,.89,1);}
 if(state!=1){rect(c,0,0,W,H,.02,.04,.07,state==0?.58:.83);rect(c,245,73,470,299,.035,.085,.14,.98);line(c,245,73,715,73,.25,1,.83,1,3);label(@"NATIVE iOS / ARCADE 01",276,94,390,30,15,YES,.38,.85,.82);label(state==0?@"NEON RIFT":state==2?@"PAUSED":@"RUN COMPLETE",276,129,420,65,46,YES,.88,1,.98);label(state==0?@"Survive the swarm. Move and blast.":state==2?@"Your run is waiting.":[NSString stringWithFormat:@"SCORE %d  /  WAVE %d",score,wave],278,200,415,32,19,NO,.69,.83,.9);rect(c,278,249,404,58,.28,.92,.78,1);label(state==0?@"START RUN  >":state==2?@"RESUME  >":@"PLAY AGAIN  >",307,265,350,34,22,YES,.03,.13,.16);label([NSString stringWithFormat:@"BEST %06d  •  OFFLINE  •  NO WEBVIEW",best],278,326,410,27,15,YES,.61,.77,.84);}
 CGContextRestoreGState(c);}
@end
@interface RiftController:UIViewController @end
@implementation RiftController
-(void)loadView {self.view=[[RiftView alloc] initWithFrame:CGRectZero];}
-(BOOL)prefersStatusBarHidden{return YES;}
-(BOOL)prefersHomeIndicatorAutoHidden{return YES;}
@end
@interface RiftSceneDelegate:UIResponder<UIWindowSceneDelegate> @property(strong,nonatomic) UIWindow*window; @end
@implementation RiftSceneDelegate
-(void)scene:(UIScene*)scene willConnectToSession:(UISceneSession*)session options:(UISceneConnectionOptions*)options {if(![scene isKindOfClass:[UIWindowScene class]])return;self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene*)scene];self.window.rootViewController=[[RiftController alloc] init];[self.window makeKeyAndVisible];}
@end
@interface RiftAppDelegate:UIResponder<UIApplicationDelegate> @end
@implementation RiftAppDelegate
-(BOOL)application:(UIApplication*)app didFinishLaunchingWithOptions:(NSDictionary*)options {return YES;}
@end
int main(int argc,char**argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([RiftAppDelegate class]));}}
