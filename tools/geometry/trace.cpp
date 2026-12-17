#include <algorithm>
#include <cmath>
#include <iostream>
#include <string>
#include <vector>

using std::min, std::max, std::vector;
constexpr float farAway = 1e30f;

struct V {
    float x, y, z;
    float operator[](int i) const { return i==0 ? x : i==1 ? y : z; }
    V operator+(V b) const { return {x+b.x, y+b.y, z+b.z}; }
    V operator-(V b) const { return {x-b.x, y-b.y, z-b.z}; }
    V operator*(V b) const { return {x*b.x, y*b.y, z*b.z}; }
    V operator*(float b) const { return {x*b, y*b, z*b}; }
};
std::istream& operator>>(std::istream& in, V& v) { return in >> v.x >> v.y >> v.z; }
float dot(V a, V b) { return a.x*b.x + a.y*b.y + a.z*b.z; }
V cross(V a, V b) { return {a.y*b.z-a.z*b.y, a.z*b.x-a.x*b.z, a.x*b.y-a.y*b.x}; }
V unit(V v) { return v * (1.f / std::sqrt(max(1e-30f,dot(v,v)))); }
V absV(V v) { return {std::abs(v.x),std::abs(v.y),std::abs(v.z)}; }
V mix(V a, V b, float t) { return a + (b-a)*std::clamp(t,0.f,1.f); }
float inv(float a) { return a != 0 ? 1.f/a : farAway; }
float sign(float a) { return std::copysign(1.f,a); }
float linear(float v) { return v<=.04045f ? v/12.92f : std::pow((v+.055f)/1.055f,2.4f); }
float srgb(float v) { return v<=.0031308f ? v*12.92f : 1.055f*std::pow(v,1.f/2.4f)-.055f; }
V rgb(V a) { return {srgb(a.x),srgb(a.y),srgb(a.z)}; }
V lin(V a) { return {linear(a.x),linear(a.y),linear(a.z)}; }

struct Ray {
    V p,d,id;
    Ray(V p, V d) : p(p),d(d),id{inv(d.x),inv(d.y),inv(d.z)} {}
};
struct Box {
    V lo{farAway,farAway,farAway}, hi{-farAway,-farAway,-farAway};
    void add(const Box& b) {
        lo={min(lo.x,b.lo.x),min(lo.y,b.lo.y),min(lo.z,b.lo.z)};
        hi={max(hi.x,b.hi.x),max(hi.y,b.hi.y),max(hi.z,b.hi.z)};
    }
    float area() const { V a=hi-lo; return a.x*a.y+a.x*a.z+a.y*a.z; }
    float entry(const Ray& r, float tmin) const {
        V a=(lo-r.p)*r.id, b=(hi-r.p)*r.id;
        float t0=max(max(tmin,min(a.x,b.x)),max(min(a.y,b.y),min(a.z,b.z)));
        float t1=min(max(a.x,b.x),min(max(a.y,b.y),max(a.z,b.z)));
        return t1>=t0 ? t0 : farAway;
    }
};

enum Shape { Block, Ball, Cylinder, Wedge, CornerWedge };
struct Part {
    int shape;
    V pos, x, y, z, base;
    Box bounds;
    float transparency, shine=.007f, exponent=15;
    bool neon=false;
    bool read() {
        std::string material;
        V size, r0, r1, r2, color;
        if (!(std::cin >> shape >> material >> size >> pos >> r0 >> r1 >> r2 >> color >> transparency))
            return false;
        V a=V{r0.x,r1.x,r2.x}*(size.x*.5f);
        V b=V{r0.y,r1.y,r2.y}*(size.y*.5f);
        V c=V{r0.z,r1.z,r2.z}*(size.z*.5f);
        V radius=absV(a)+absV(b)+absV(c);
        bounds={pos-radius,pos+radius};
        // Invert the supplied, possibly rounded transform, including the half-sizes.
        float det=dot(a,cross(b,c));
        if (det==0) return false;
        x=cross(b,c)*(1/det); y=cross(c,a)*(1/det); z=cross(a,b)*(1/det);
        base=lin(color);
        neon=material=="Neon";
        if (material=="Metal" || material=="DiamondPlate" || material=="Foil" ||
            material=="CorrodedMetal") { shine=.42f; exponent=48; }
        else if (material=="Glass" || material=="Ice") { shine=.55f; exponent=100; }
        else if (material=="SmoothPlastic" || material=="Plastic") { shine=.10f; exponent=52; }
        else if (material=="Wood" || material=="WoodPlanks") { shine=.025f; exponent=30; }
        else if (material=="Fabric" || material=="Grass" || material=="LeafyGrass") shine=0;
        return true;
    }
    V local(V a) const { return {dot(x,a),dot(y,a),dot(z,a)}; }
    static bool slab(float o, float d, float& t0, float& t1) {
        if (d==0) return std::abs(o)<=1;
        float k=1/d, a=(-1-o)*k, b=(1-o)*k;
        t0=max(t0,min(a,b)); t1=min(t1,max(a,b));
        return t1>=t0;
    }
    static bool clip(float o, float d, float& t0, float& t1) {
        if (d==0) return o<=0;
        float t=-o/d;
        if (d>0) t1=min(t1,t); else t0=max(t0,t);
        return t1>=t0;
    }
    float hit(const Ray& r, float tmin) const {
        V o=local(r.p-pos), d=local(r.d);
        float t0=-farAway, t1=farAway;
        if (shape!=Ball && !slab(o.x,d.x,t0,t1)) return farAway;
        if (shape==Cylinder || shape==Ball) {
            if (shape==Cylinder) o.x=d.x=0;
            float a=dot(d,d);
            if (a==0) {
                if (dot(o,o)>1) return farAway;
            } else {
                float mid=-dot(o,d)/a;
                V closest=o+d*mid;
                float h=1-dot(closest,closest);
                if (h<0) return farAway;
                float span=std::sqrt(h/a);
                t0=max(t0,mid-span); t1=min(t1,mid+span);
                if (t0>t1) return farAway;
            }
        } else {
            if (!slab(o.y,d.y,t0,t1) || !slab(o.z,d.z,t0,t1)) return farAway;
            // Wedge high edge is +Z; CornerWedge has one high vertex (+X,+Y,-Z).
            if (shape==Wedge && !clip(o.y-o.z,d.y-d.z,t0,t1)) return farAway;
            if (shape==CornerWedge && (!clip(o.y-o.x,d.y-d.x,t0,t1) ||
                                      !clip(o.y+o.z,d.y+d.z,t0,t1))) return farAway;
        }
        float t=t0>=0 ? t0 : t1;
        return t>=tmin ? t : farAway;
    }
    V normal(V world) const {
        V q=local(world-pos), a=absV(q);
        if (shape==Ball) return unit(x*q.x+y*q.y+z*q.z);
        if (shape==Cylinder) {
            if (a.x*a.x>=q.y*q.y+q.z*q.z) return unit(x)*sign(q.x);
            return unit(y*q.y+z*q.z);
        }
        float nearest=max(a.x,max(a.y,a.z))-1;
        if (shape==Wedge && q.y-q.z>=nearest) return unit(y-z);
        if (shape==CornerWedge && max(q.y-q.x,q.y+q.z)>=nearest)
            return q.x < -q.z ? unit(y-x) : unit(y+z);
        if (a.x>=max(a.y,a.z)) return unit(x)*sign(q.x);
        if (a.y>=a.z) return unit(y)*sign(q.y);
        return unit(z)*sign(q.z);
    }
};

vector<Part> parts;
struct Node {
    Box box;
    int left=-1, right=-1, begin, end;
};
vector<Node> tree;

// Surface-area splits isolate very large background parts from small nearby details.
constexpr int maxDepth=64;
int build(int start, int end, int depth=0) {
    int index=tree.size();
    tree.emplace_back();
    Node& node=tree[index];
    node.begin=start; node.end=end;
    for (int i=start; i<end; i++) node.box.add(parts[i].bounds);
    if (end-start<=2 || depth>=maxDepth) return index;
    int axis=0, split=(start+end)/2;
    float best=farAway;
    auto sort=[&](int k) {
        std::sort(parts.begin()+start,parts.begin()+end,
                  [=](const Part& a,const Part& b){return a.pos[k]<b.pos[k];});
    };
    vector<float> prefix(end-start);
    for (int k=0;k<3;k++) {
        sort(k);
        Box l,r;
        for (int i=start;i<end;i++) {
            l.add(parts[i].bounds);
            prefix[i-start]=l.area()*(i+1-start);
        }
        for (int i=end-1;i>start;i--) {
            r.add(parts[i].bounds);
            float cost=prefix[i-start-1]+r.area()*(end-i);
            if (cost<best || (cost==best && std::abs(2*i-start-end)<std::abs(2*split-start-end))) {
                best=cost; axis=k; split=i;
            }
        }
    }
    sort(axis);
    node.left=build(start,split,depth+1);
    node.right=build(split,end,depth+1);
    return index;
}

const V sun=unit({-.68f,.76f,.47f}), sunlight{1.17f,.88f,.61f};
struct Hit { float dist=farAway, transmission=1; int id=-1; };

template<bool shadow>
Hit trace(const Ray& r, float tmin, int ignore=-1) {
    Hit hit;
    if (tree.empty()) return hit;
    struct Job { int id; float t; };
    Job stack[maxDepth+1]={{0,0}};
    int n=1;
    while (n) {
        Job job=stack[--n];
        if (job.t>=hit.dist) continue;
        const Node& node=tree[job.id];
        if (node.left<0) {
            for (int i=node.begin;i<node.end;i++) {
                if (i==ignore) continue;
                float t=parts[i].hit(r,tmin);
                if (t>=hit.dist) continue;
                if constexpr (shadow) {
                    hit.transmission*=parts[i].transparency;
                    if (hit.transmission==0) return hit;
                } else { hit.id=i; hit.dist=t; }
            }
        } else {
            Job a{node.left,tree[node.left].box.entry(r,tmin)};
            Job b{node.right,tree[node.right].box.entry(r,tmin)};
            if (a.t>b.t) std::swap(a,b);
            if (b.t<hit.dist) stack[n++]=b;
            if (a.t<hit.dist) stack[n++]=a;
        }
    }
    return hit;
}

V sky(float y) {
    V peach{1,.766f,.564f}, cream{1,.86f,.757f}, blue{.48f,.69f,.86f};
    if (y<0) return mix(peach,{.685f,.686f,.738f},-y*2);
    if (y<.13f) return mix(peach,cream,y/.13f);
    if (y<.53f) return mix(cream,blue,(y-.13f)/.4f);
    return mix(blue,{.27f,.51f,.75f},(y-.53f)/.47f);
}
V shade(const Ray& r, const Hit& hit) {
    const Part& p=parts[hit.id];
    V color=p.base;
    if (!p.neon) {
        V world=r.p+r.d*hit.dist, n=p.normal(world);
        V ambient=mix({.21f,.185f,.208f},{.455f,.493f,.61f},(n.y+1)*.5f);
        color=p.base*ambient;
        float light=dot(n,sun);
        if (light>0) {
            float vis=trace<true>(Ray(world+n*.00025f,sun),.00015f,hit.id).transmission;
            float spec=p.shine*std::pow(max(0.f,dot(n,unit(sun-r.d))),p.exponent);
            color=color+(p.base*light+V{spec,spec,spec})*sunlight*vis;
        }
    }
    V fog=mix({.957f,.828f,.787f},{.75f,.826f,.925f},r.d.y*2);
    return mix(rgb(color),fog,1-std::exp(-.00076f*hit.dist));
}
V sample(const Ray& r) {
    float tmin=.005f, weight=1;
    V color{};
    while (weight>.001f) {
        Hit hit=trace<false>(r,tmin);
        if (hit.id<0) return color+sky(r.d.y)*weight;
        float tr=parts[hit.id].transparency;
        color=color+shade(r,hit)*(weight*(1-tr));
        weight*=tr;
        tmin=std::nextafter(hit.dist,farAway);
    }
    return color;
}

int main() {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);
    int width,height,count;
    V eye,target;
    float fov;
    if (!(std::cin >> width >> height >> count >> eye >> target >> fov)) return 1;
    parts.reserve(count);
    for (int i=0;i<count;i++) {
        Part p;
        if (!p.read()) { std::cerr<<"Invalid transform or fields on part "<<i<<'\n'; return 1; }
        if (p.transparency<1) parts.push_back(p);
    }
    tree.reserve(2*parts.size());
    if (!parts.empty()) build(0,parts.size());
    V forward=unit(target-eye);
    V right=unit(cross(forward,std::abs(forward.y)>.99999f ? V{0,0,-1} : V{0,1,0}));
    V up=cross(right,forward);
    float focal=height*.5f/std::tan(fov*3.14159265f/360.f);
    vector<unsigned char> output(width*height*3);
    const float samples[4][2]={{.125f,.375f},{.625f,.125f},{.875f,.625f},{.375f,.875f}};
    #pragma omp parallel for num_threads(2) schedule(dynamic,4)
    for (int y=0;y<height;y++) {
        for (int x=0;x<width;x++) {
            V col{};
            for (auto& s:samples) {
                V d=forward*focal+right*(x+s[0]-width*.5f)+up*(height*.5f-y-s[1]);
                col=col+sample({eye,unit(d)});
            }
            for (int i=0;i<3;i++)
                output[(y*width+x)*3+i]=static_cast<unsigned char>(std::clamp(col[i]*63.75f+.5f,0.f,255.f));
        }
    }
    std::cout.write(reinterpret_cast<char*>(output.data()),output.size());
}
