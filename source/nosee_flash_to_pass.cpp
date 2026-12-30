// nosee_flash_to_pass.asi: game-side part of scripts\nosee_flash_to_pass.luau, for VISE / GTA VI 1.0.2.1. A traffic car drives along a
// table of route points it planned itself. This reads that table and moves the driven points sideways, the way the
// game's own VEHICLE::_SET_DRIVING_WAYPOINT_LATERAL_OFFSET does for cars on a recorded route. The car keeps its route,
// its turns and its brakes. The game builds the table anew all the time, so a shift lasts only while it is asked for.
//
//   in:  "nosee_flash:route"        "h0 h1 h2 h3 x y metres boost want cap"   the car's handle, where it is, metres to the right,
//                           speed factor, 1 to get an answer, and the highest speed in m/s (0: none). "keep" as metres only reads,
//                           "own" sets the speed and leaves the line as the driver has it.
//   in:  "nosee_flash:lane"      "h0 h1 h2 h3 x y side lead length metres"   side 1 or -1: the car takes the lane on its right or left, beginning
//                           `lead` metres ahead and done `length` metres after that. side 0: it keeps `metres` to the right for a while.
//                           side 1 or -1 with metres 1: it does not change lanes to the other side by itself now (11: it was about to, 12: it was not).
//   out: "nosee_flash:lane_info" {"k":...,"s":0,"l":lane before,"n":lanes there,"m":metres that lane goes on}  "s": 0 done, 10 it was doing that by
//                           itself and now stays there, 6 its list does not match, 7 busy changing lanes, 8 no such lane for that long,
//                           9 another kind of route, 1 2 3 5 as below
//   out: "nosee_flash:phone"    {"open":true}   whether the phone is out, on ViceHook
//   out: "nosee_flash:pad"      {"b":buttons,"k":kind}   the controller buttons that are down, read by kolver.h
//   in:  "nosee_flash:scan"       "x y z half"   where you are: every vehicle within 280 m, with the half-loaded and parked ones when half is 1
//   out: "nosee_flash:scan_info" {"c":"h0 h1 h2 h3 x y;...","o":"slot x y z;..."}  c: cars that drive in traffic, o: the others. The game's
//                           own functions fault on those, so no handle is made for them.
//   out: "nosee_flash:route_info"  {"k":"h0-h1-h2-h3","s":0,"t":speed the route allows here,"o":metres before this shift,"w":lane width,"a":0 when these are known:"r","f":metres that a lane
//                           goes on to the right and left,"c":the side it is changing to by itself,"n":lanes,"p":"x y x y ..."}  points from the car on;
//                           "s" is not 0 when it did not work: 1 no car, 2 no driving task, 3 no route, 4 not at the car,
//                           5 fault
//
// Lanes: every entry of a car's node list (car's AI part +0x5D0: 8 bytes each, +0 road node, +4 link, +6 lane counted from the
// left) says which lane it drives in from there on. The game builds the route from that list (route vtable +0x38), so a lane
// written there is the car's own plan: its line, its bends, its brakes and who it minds all go by it. Moving only the driven
// points, as before, left the rest of the plan in the old lane, and the two pulled at the car. A point's +0xA4 is a part of a
// lane on top of that (the game's own way of going around things); it makes the change a curve and not a step.
// +0xAD holds the planned lane in its high half and a passing one in its low half. Seen in 0x2F6140, 0x51C2A40, 0x51BFAE0.
//
// Layout (VISE docs\re-deep\vehicles-driving-traffic-1.0.2.1.md section 10, and the code at 0x64D4C0 / 0x76E890): the
// route has its count at +0x15F0 and 0xA0-byte points: +0x20 lane centre, +0x30 the driven point, +0x78 speed m/s,
// +0x8C lane width.

#define _CRT_SECURE_NO_WARNINGS
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <vise.h>
#include "kolver.h"

#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <initializer_list>

namespace {

constexpr uint32_t kBuildStamp = 1794606036u; // game 1.0.2.1
struct Known { uintptr_t rva; uint8_t start[8]; };
constexpr Known kResolve{0x00D35050, {0x56, 0x48, 0x83, 0xEC, 0x20, 0xE8, 0x76, 0x22}};   // vehicle* fn(handle16*)
constexpr Known kComponent{0x04FE39F0, {0x89, 0xC8, 0x25, 0x00, 0x00, 0x3E, 0x00, 0x3D}}; // ai* fn(uint32 index)
constexpr Known kFindTask{0x04F3EA40, {0x44, 0x8B, 0x41, 0x10, 0x41, 0x83, 0xF8, 0xFF}};  // task* fn(manager*, uint32 type)
constexpr Known kShift{0x0064D4C0, {0x56, 0x48, 0x83, 0xEC, 0x70, 0xC5, 0x78, 0x29}};     // void fn(route*, float metres)
// For the list of far cars. The pool is only read, nothing is locked. Layout: VISE docs\architecture\gta6-scarlett-ecs-reference.md 5.2
// and docs\re-deep\world-time-density-1.0.2.1.md section 7.
constexpr Known kToHandle{0x002A6520, {0x41, 0x56, 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC}};  // void fn(entity*, handle16*, int mode)
// A person's part. The game reads its +0x650 without a test, and far, half-loaded people lack it.
constexpr Known kSeats{0x04DA10F0, {0x89, 0xC8, 0x25, 0x00, 0x00, 0x3E, 0x00, 0x3D}};     // component* fn(uint32 index)
constexpr Known kSeatsOf{0x04EB3780, {0xB8, 0x11, 0x05, 0x00, 0x00, 0x48, 0x8D, 0x15}};   // vehicle's seat part* fn(uint32 index)
constexpr Known kSitter{0x04DB6390, {0x83, 0xFA, 0x0F, 0x77, 0x5F, 0x89, 0xD0, 0x8B}};    // ped* fn(seats*, int seat), 0: the driver
constexpr Known kMind{0x04E24670, {0x89, 0xC8, 0x25, 0x00, 0x00, 0x3E, 0x00, 0x3D}};      // AI part* fn(uint32 index)
constexpr Known kLanesOn{0x002F4CC0, {0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x30, 0x4C}};   // void fn(list*, int from, vec*): picks the lanes from there on
constexpr Known kFromList{0x002F4B70, {0x48, 0x83, 0xEC, 0x38, 0x44, 0x8A, 0x89, 0x14}};  // void fn(route*, vehicle*, list*)
constexpr Known kRebuild{0x002F4B10, {0x45, 0x31, 0xC0, 0xE9, 0x08, 0x00, 0x00, 0x00}};   // void fn(route*, vehicle*)
constexpr uintptr_t kRouteTable = 0x063CD510;
constexpr uintptr_t kRoads = 0x0A9E88C0;
constexpr uintptr_t kVehiclePool = 0x0ABBE8C8;
constexpr uint32_t kTrafficTask = 0x204;
constexpr uintptr_t kTrafficTaskTable = 0x066BE710;

const vise_host_api_v1* g_host = nullptr;
vise_handle_t g_sub{}, g_sub2{}, g_sub3{};
uintptr_t g_image = 0;
bool g_off = false, g_list_off = false;
int g_faults = 0;
float g_sign = 0.0f; // which way the game's function shifts: measured once

struct Boost { uint32_t car[4]; float before[35], written[35]; int n; };
Boost g_boost[32]{};
int g_next = 0;

// The curve of a lane change: how much of a lane is still missing at each road node. Put back when the game clears it.
struct Ramp { uint32_t car[4], node[35]; float part[35]; int n; };
Ramp g_ramp[32]{};
int g_next_ramp = 0;

void log_line(vise_log_level_t level, const char* text)
{
    if (g_host && g_host->log)
        g_host->log(g_host->ctx, level, vise_str_view_t{text, std::strlen(text)});
}

bool rd(uintptr_t a, void* out, size_t n)
{
    if (a < 0x10000 || a > 0x7FFFFFFFFFFFull)
        return false;
    __try {
        std::memcpy(out, reinterpret_cast<const void*>(a), n);
        return true;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        g_faults++; // Vodka writes a whole stack to its log for each: far too slow to go on with
        return false;
    }
}

template <class T> T get(uintptr_t a)
{
    T v{};
    rd(a, &v, sizeof v);
    return v;
}

struct P { float x, y, z; };
P lane(uintptr_t route, int i) { return get<P>(route + 0x20 + i * 0xA0ull); }
P driven(uintptr_t route, int i) { return get<P>(route + 0x30 + i * 0xA0ull); }

// How far right of the lane's middle the driven point i is.
float offset_at(uintptr_t route, int n, int i)
{
    const int a = i > 0 ? i - 1 : 0, b = i + 1 < n ? i + 1 : n - 1;
    const P p = lane(route, a), q = lane(route, b), m = lane(route, i), d = driven(route, i);
    const float dx = q.x - p.x, dy = q.y - p.y, len = std::sqrt(dx * dx + dy * dy);
    return len > 0.1f ? ((d.x - m.x) * dy - (d.y - m.y) * dx) / len : 0.0f;
}

uintptr_t route_of(const uint32_t* h, int& status, uintptr_t* vehicle = nullptr)
{
    alignas(16) uint32_t handle[4] = {h[0], h[1], h[2], h[3]};
    status = 1;
    const auto car = reinterpret_cast<uintptr_t (*)(void*)>(g_image + kResolve.rva)(handle);
    if (!car)
        return 0;
    const auto ai = reinterpret_cast<uintptr_t (*)(uint32_t)>(g_image + kComponent.rva)(get<uint32_t>(car + 0x9C));
    if (vehicle)
        *vehicle = car;
    status = 2;
    const auto manager = ai ? get<uintptr_t>(ai + 0x78) : 0;
    if (!manager)
        return 0;
    const auto task = reinterpret_cast<uintptr_t (*)(uintptr_t, uint32_t)>(g_image + kFindTask.rva)(manager, kTrafficTask);
    if (!task || get<uintptr_t>(task) != g_image + kTrafficTaskTable)
        return 0;
    status = 3;
    const auto route = get<uintptr_t>(task + 0x268);
    const int n = route ? get<int>(route + 0x15F0) : 0;
    if (n < 4 || n > 35)
        return 0;
    status = 0;
    return route;
}

// Scales the route's speeds. The points move along in the table, so a speed written before is known by its value; it is
// always scaled from what the game had there, and a factor of 1 puts that back.
void speed(uintptr_t route, int n, const uint32_t* car, float boost, float cap)
{
    Boost* b = nullptr;
    for (auto& e : g_boost)
        if (e.n && std::memcmp(e.car, car, sizeof e.car) == 0)
            b = &e;
    if (!b) {
        if (boost == 1.0f && cap <= 0.0f)
            return;
        b = &g_boost[g_next++ % 32];
        *b = Boost{};
        std::memcpy(b->car, car, sizeof b->car);
    }
    Boost now{};
    std::memcpy(now.car, car, sizeof now.car);
    float game[35];
    for (int i = 0; i < n; i++) {
        game[i] = get<float>(route + 0x78 + i * 0xA0ull);
        const float v = game[i];
        for (int j = 0; j < b->n; j++)
            if (std::fabs(b->written[j] - v) < 1e-3f)
                game[i] = b->before[j];
    }
    for (int i = 0; i < n; i++) {
        const uintptr_t at = route + 0x78 + i * 0xA0ull;
        const float v = get<float>(at), before = game[i];
        if (!(before > 1.0f && before < 70.0f))
            continue;
        float f = 1.0f;
        if (boost > 1.0f) { // a point slower than the road around it is a bend: no extra speed there
            float top = before;
            for (int j = i > 4 ? i - 4 : 0; j < n && j <= i + 4; j++)
                if (game[j] < 70.0f && game[j] > top)
                    top = game[j];
            f = (before / top - 0.6f) / 0.35f;
            f = 1.0f + (boost - 1.0f) * (f < 0.0f ? 0.0f : f > 1.0f ? 1.0f : f);
        }
        float to = boost < 1.0f ? before * boost : before * f > 54.0f ? (before > 54.0f ? before : 54.0f) : before * f;
        if (cap > 0.0f && to > cap)
            to = cap + 0.004f * static_cast<float>(i); // each its own value: a point is known again by it
        if (to != v)
            *reinterpret_cast<float*>(at) = to;
        if (to != before) {
            now.before[now.n] = before;
            now.written[now.n++] = to;
        }
    }
    *b = now;
}

// One car's node list and route, as far as they match.
struct Plan {
    uintptr_t car, route, mind, list;
    int n, count, at; // route points, list entries, the piece the car is on
    float s[35], here; // metres along the lane's middle, and where the car is
};

// How many lanes go the car's way on the piece after list entry i. 0: not known.
int lanes_at(uintptr_t list, int i)
{
    const uint32_t node = get<uint32_t>(list + i * 8ull), region = node & 0xFFFF;
    const int link = get<int16_t>(list + i * 8ull + 4);
    if (region > 0x12BF || link < 0)
        return 0;
    const auto roads = get<uintptr_t>(g_image + kRoads);
    const auto part = roads ? get<uintptr_t>(roads + region * 8ull + 0xC30) : 0;
    if (!part || link >= get<uint16_t>(part + 0x18))
        return 0;
    const auto links = get<uintptr_t>(part + 0x10);
    return links ? get<uint8_t>(links + link * 0x20ull + 0x1B) : 0;
}

int lane_in(uintptr_t list, int i) { return get<int8_t>(list + i * 8ull + 6); }

int plan_of(const uint32_t* h, float x, float y, Plan& p)
{
    int status = 0;
    p.route = route_of(h, status, &p.car);
    if (!p.route)
        return status;
    if (get<uintptr_t>(p.route) != g_image + kRouteTable)
        return 9;
    p.mind = reinterpret_cast<uintptr_t (*)(uint32_t)>(g_image + kMind.rva)(get<uint32_t>(p.car + 0x9C));
    if (!p.mind)
        return 9;
    p.list = p.mind + 0x5D0;
    p.n = get<int>(p.route + 0x15F0);
    p.count = get<int>(p.list + 0x12C);
    if (p.count < 4 || p.count > 35)
        return 6;
    if (p.n > p.count)
        return 6;
    for (int i = 0; i < p.n; i++)
        if (get<uint32_t>(p.route + 0x68 + i * 0xA0ull) != get<uint32_t>(p.list + i * 8ull))
            return 6;
    float best = 1e9f;
    p.s[0] = 0;
    p.at = 0;
    for (int i = 0; i + 1 < p.n; i++) {
        const P a = lane(p.route, i), b = lane(p.route, i + 1);
        const float dx = b.x - a.x, dy = b.y - a.y, len = std::sqrt(dx * dx + dy * dy);
        p.s[i + 1] = p.s[i] + len;
        if (len < 0.1f)
            continue;
        float t = ((x - a.x) * dx + (y - a.y) * dy) / len;
        t = t < 0 ? 0 : t > len ? len : t;
        const float ex = a.x + dx * t / len - x, ey = a.y + dy * t / len - y, d = ex * ex + ey * ey;
        if (d < best) {
            best = d;
            p.at = i;
            p.here = p.s[i] + t;
        }
    }
    return best < 15.0f * 15.0f ? 0 : 4;
}

// How far the lane on one side goes on beside the car's own, in metres from the car.
float beside(const Plan& p, int side)
{
    int i = p.at;
    for (; i + 1 < p.n; i++) {
        const int to = lane_in(p.list, i) + side;
        if (to < 0 || to >= lanes_at(p.list, i))
            break;
    }
    const float d = p.s[i] - p.here;
    return d > 0 ? d : 0;
}

// The game's own change of lanes under way: 0 none, else its side. `stay` makes it the car's plan instead of a visit.
// `drop`: a change to that side leads to its own lane instead, so there is none.
int passing(const Plan& p, int stay, int drop = 0)
{
    const uintptr_t m = p.mind + 0x130;
    const int n = get<int>(m + 0x47C);
    const auto all = get<uintptr_t>(m + 0x110);
    int side = 0;
    for (int i = 0; all && i < n && i < 16; i++) {
        const uintptr_t e = all + get<uint8_t>(m + 0x480 + i) * 0xD8ull;
        const int from = get<int16_t>(e + 4), len = get<int>(e + 0xC);
        const auto at = get<uintptr_t>(e + 0x10);
        if (get<uint8_t>(e + 0xD2) || !get<uint8_t>(e + 0xD5) || !(get<uint8_t>(e + 0xD3) & 1) || !at || len <= 0 || len > 35)
            continue;
        for (int j = 0; j < len; j++) {
            const int k = from + j, to = get<uint8_t>(at + j * 16ull + 0xC) & 0xF;
            if (k < p.at || k >= p.n || to == 0xF)
                continue;
            const int own = get<uint8_t>(p.route + k * 0xA0ull + 0xAD) >> 4;
            if (to == own || own == 0xF)
                continue;
            side = to > own ? 1 : -1;
            if (drop == side)
                *reinterpret_cast<uint8_t*>(at + j * 16ull + 0xC) = static_cast<uint8_t>((get<uint8_t>(at + j * 16ull + 0xC) & 0xF0) | own);
            if (stay == side) // the lane it would go back to afterwards
                *reinterpret_cast<uint8_t*>(at + j * 16ull + 0xD) = static_cast<uint8_t>(to);
        }
    }
    return side;
}

void rebuild(uintptr_t route, uintptr_t car) { reinterpret_cast<void (*)(uintptr_t, uintptr_t)>(g_image + kRebuild.rva)(route, car); }

Ramp* ramp_of(const uint32_t* h)
{
    for (auto& r : g_ramp)
        if (r.n && std::memcmp(r.car, h, sizeof r.car) == 0)
            return &r;
    return nullptr;
}

// Writes the curve into the route where it is not there. True: something was written.
bool ramp_set(uintptr_t route, int n, const Ramp& r)
{
    bool wrote = false;
    for (int i = 0; i < n; i++) {
        const uint32_t node = get<uint32_t>(route + 0x68 + i * 0xA0ull);
        for (int j = 0; j < r.n; j++) {
            auto* part = reinterpret_cast<float*>(route + 0xA4 + i * 0xA0ull);
            if (r.node[j] == node && std::fabs(*part - r.part[j]) > 0.01f) {
                *part = r.part[j];
                wrote = true;
            }
        }
    }
    return wrote;
}

float ease(float t) { return t <= 0 ? 0.0f : t >= 1 ? 1.0f : 0.5f - 0.5f * std::cos(t * 3.14159265f); }

struct Told { int lane, lanes; float metres; };

int change(const uint32_t* h, float x, float y, int side, float lead, float length, float metres, Told& told)
{
    __try {
        Plan p{};
        const int bad = plan_of(h, x, y, p);
        if (bad)
            return bad;
        told.lane = lane_in(p.list, p.at);
        told.lanes = lanes_at(p.list, p.at);
        if (side && metres != 0.0f) // it has just made room: not back in front of you
            return passing(p, 0, -side) == -side ? 11 : 12;
        const int own = passing(p, side);
        if (own)
            return own == side ? 10 : 7;
        const float start = p.here + lead;
        int k = p.at + 1;
        while (k < p.n && p.s[k] <= start)
            k++;
        Ramp r{};
        std::memcpy(r.car, h, sizeof r.car);
        if (side == 0) {
            if (p.s[p.n - 1] < start + length)
                return 8;
            for (int i = k; i < p.n && p.s[i] < start + length; i++) {
                const float up = ease((p.s[i] - start) / (length * 0.3f)), down = ease((start + length - p.s[i]) / (length * 0.3f));
                const float w = get<float>(p.route + 0x8C + i * 0xA0ull);
                r.node[r.n] = get<uint32_t>(p.list + i * 8ull);
                r.part[r.n++] = w > 2.0f ? 2.0f * metres / w * (up < down ? up : down) : 0.0f;
            }
        } else {
            told.metres = beside(p, side);
            if (told.metres < lead + length + 8.0f || k >= p.n - 1)
                return 8;
            int b = k;
            for (; b < p.count - 1; b++) {
                const int to = lane_in(p.list, b) + side;
                if (to < 0 || to >= lanes_at(p.list, b))
                    break;
            }
            for (int i = k; i < b; i++)
                *reinterpret_cast<int8_t*>(p.list + i * 8ull + 6) = static_cast<int8_t>(lane_in(p.list, i) + side);
            if (b == p.count - 1) // the end of the list: no road after it yet
                *reinterpret_cast<int8_t*>(p.list + b * 8ull + 6) = static_cast<int8_t>(lane_in(p.list, b - 1));
            else // another road: the game picks the lanes that follow from this one
                reinterpret_cast<void (*)(uintptr_t, int, void*)>(g_image + kLanesOn.rva)(p.list, b, nullptr);
            *reinterpret_cast<uint32_t*>(p.list + 0x120) = 0; // the lanes' checksum: to be made again
            for (int i = k; i < b && p.s[i] < start + length; i++) {
                r.node[r.n] = get<uint32_t>(p.list + i * 8ull);
                float over = ease((p.s[i] - start) / length); // the part of the way that is done there
                const float t = i == k ? (p.here - p.s[k - 1]) / (p.s[k] - p.s[k - 1] + 0.01f) : 0.0f;
                if (t > 0.05f && over * t > 0.12f) // the line is straight from the point behind the car to this one: no jolt
                    over = 0.12f / t;
                r.part[r.n++] = -2.0f * static_cast<float>(side) * (1.0f - over);
            }
            reinterpret_cast<void (*)(uintptr_t, uintptr_t, uintptr_t)>(g_image + kFromList.rva)(p.route, p.car, p.list);
        }
        Ramp* keep = ramp_of(h);
        if (!keep)
            keep = &g_ramp[g_next_ramp++ % 32];
        *keep = r;
        const int n = get<int>(p.route + 0x15F0);
        if (r.n && n > 0 && n <= 35 && ramp_set(p.route, n, r))
            rebuild(p.route, p.car);
        return 0;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        return 5;
    }
}

// The whole job, guarded. Returns the status; fills json when asked.
int work(const uint32_t* h, float x, float y, bool keep, bool own, float metres, float boost, bool want, float cap, char* json, int size)
{
    __try {
        int status = 0, first = 0;
        uintptr_t car = 0;
        const uintptr_t route = route_of(h, status, &car);
        if (!route)
            return status;
        const int n = get<int>(route + 0x15F0);
        if (const Ramp* r = keep ? nullptr : ramp_of(h))
            if (ramp_set(route, n, *r))
                rebuild(route, car);
        float best = 1e9f;
        for (int i = 0; i < n; i++) {
            const P p = lane(route, i);
            const float d = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y);
            if (d < best) {
                best = d;
                first = i;
            }
        }
        if (!(best < 30.0f * 30.0f))
            return 4;
        float target = 0.0f; // points without a speed of their own hold a huge number
        for (int i = first; i < n && target == 0.0f; i++) {
            const float v = get<float>(route + 0x78 + i * 0xA0ull);
            if (v > 1.0f && v < 70.0f)
                target = v;
        }
        const float held = offset_at(route, n, first); // before this shift: did the last one hold?
        if (!keep) {
            if (own) {
                speed(route, n, h, boost, cap);
            } else {
            const auto shift = reinterpret_cast<void (*)(uintptr_t, float)>(g_image + kShift.rva);
            if (g_sign == 0.0f && std::fabs(metres) > 0.2f) {
                shift(route, metres);
                const float got = offset_at(route, n, n / 2);
                g_sign = got * metres >= 0.0f ? 1.0f : -1.0f;
                char line[120];
                std::snprintf(line, sizeof line, "nosee_flash_to_pass: asked %.2f m, the driven point moved %.2f m", metres, got);
                log_line(VISE_LOG_INFO, line);
            }
            shift(route, g_sign == 0.0f ? metres : metres * g_sign);
            speed(route, n, h, boost, cap);
            }
        }
        if (want) {
            Plan plan{};
            const int known = plan_of(h, x, y, plan); // not 0: which lanes there are is not known
            int k = std::snprintf(json, size, "{\"k\":\"%u-%u-%u-%u\",\"s\":0,\"t\":%.2f,\"o\":%.2f,\"w\":%.2f,\"a\":%d,\"r\":%.0f,\"f\":%.0f,\"c\":%d,\"n\":%d,\"p\":\"", h[0], h[1], h[2], h[3], target,
                                  held, get<float>(route + 0x8C + first * 0xA0ull), known, known ? 0.0f : beside(plan, 1), known ? 0.0f : beside(plan, -1),
                                  known ? 0 : passing(plan, 0), known ? 0 : lanes_at(plan.list, plan.at));
            for (int i = first > 0 ? first - 1 : 0; i < n && k < size - 40; i++) {
                const P p = lane(route, i);
                k += std::snprintf(json + k, size - k, "%.1f %.1f ", p.x, p.y);
            }
            std::snprintf(json + k, size - k, "\"}");
        }
        return 0;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        return 5;
    }
}

// Is it driven by the ambient traffic task? Only memory is read here.
bool drives(uint32_t index)
{
    const auto ai = reinterpret_cast<uintptr_t (*)(uint32_t)>(g_image + kComponent.rva)(index);
    const auto manager = ai ? get<uintptr_t>(ai + 0x78) : 0;
    const auto task = manager ? reinterpret_cast<uintptr_t (*)(uintptr_t, uint32_t)>(g_image + kFindTask.rva)(manager, kTrafficTask) : 0;
    return task && get<uintptr_t>(task) == g_image + kTrafficTaskTable;
}

bool has_driver(uint32_t index)
{
    const auto seats = reinterpret_cast<uintptr_t (*)(uint32_t)>(g_image + kSeatsOf.rva)(index);
    const auto ped = seats ? reinterpret_cast<uintptr_t (*)(uintptr_t, int)>(g_image + kSitter.rva)(seats + 0x40, 0) : 0;
    const uint32_t who = ped ? get<uint32_t>(ped + 0x9C) : 0xFFFFFFFFu;
    const auto part = who == 0xFFFFFFFFu ? 0 : reinterpret_cast<uintptr_t (*)(uint32_t)>(g_image + kSeats.rva)(who);
    return part && get<uintptr_t>(part + 0x650);
}

struct Pool { uintptr_t items; uint32_t size, capacity, used, pad; uintptr_t pages; uint64_t free; uintptr_t slots; uint32_t mask, pad2; };
static_assert(sizeof(Pool) == 0x38);
char g_list[30000];

// Fills g_list. False after a fault.
bool list_cars(float x, float y, float z, bool others)
{
    static char whole[18000], half[11000];
    int a = 0, b = 0;
    whole[0] = half[0] = 0;
    std::strcpy(g_list, "{\"c\":\"\",\"o\":\"\"}");
    __try {
        const Pool pool = get<Pool>(get<uintptr_t>(g_image + kVehiclePool));
        if (!pool.items || pool.size != 0x100 || pool.capacity == 0 || pool.capacity > 4096 || !pool.slots || !pool.mask)
            return true;
        for (uint32_t i = 0; i < pool.capacity; i++) {
            const uint32_t slot = get<uint32_t>(pool.slots + i * 4ull);
            if ((slot & pool.mask) != pool.mask) // all ones: in use. Free slots hold the next free one, and their memory may
                continue;                        // not even exist (the game's own test at 0x4BEAB81)
            const uintptr_t car = pool.items + i * 0x100ull;
            const auto type = get<uint8_t>(car + 0x30);
            if (g_faults)
                return false;
            if (type != 2)
                continue;
            P p = get<P>(car + 0x70);
            const uint32_t sector = get<uint32_t>(car + 0x7C);
            p.x += 32.0f * static_cast<int16_t>(sector & 0xFFFF);
            p.y += 32.0f * static_cast<int16_t>(sector >> 16);
            const float ex = p.x - x, ey = p.y - y;
            if (!(ex * ex + ey * ey < 280.0f * 280.0f) || !(std::fabs(p.z - z) < 30.0f))
                continue;
            const uint32_t index = get<uint32_t>(car + 0x9C);
            if (index != 0xFFFFFFFFu && drives(index) && has_driver(index)) {
                static struct { uint32_t slot, h[4]; } known[4096]; // a slot's value changes with the car in it
                alignas(16) uint32_t h[4]{};
                if (known[i].slot == slot && known[i].h[0])
                    std::memcpy(h, known[i].h, sizeof h);
                else {
                    reinterpret_cast<void (*)(uintptr_t, void*, int)>(g_image + kToHandle.rva)(car, h, 2);
                    known[i].slot = slot;
                    std::memcpy(known[i].h, h, sizeof h);
                }
                if ((h[0] || h[1]) && a < static_cast<int>(sizeof whole) - 90)
                    a += std::snprintf(whole + a, sizeof whole - a, "%u %u %u %u %.1f %.1f;", h[0], h[1], h[2], h[3], p.x, p.y);
            } else if (others && b < static_cast<int>(sizeof half) - 60) {
                b += std::snprintf(half + b, sizeof half - b, "%u %.1f %.1f %.1f;", i, p.x, p.y, p.z);
            }
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        return false;
    }
    std::snprintf(g_list, sizeof g_list, "{\"c\":\"%s\",\"o\":\"%s\"}", whole, half);
    return true;
}

void VISE_CALL on_scan(void*, vise_str_view_t, vise_str_view_t payload)
{
    char text[200] = {};
    if (g_off || g_list_off || !g_host || !payload.data || payload.len < 8 || payload.len >= sizeof text)
        return;
    std::memcpy(text, payload.data, payload.len);
    char* p = text[0] == '"' ? text + 1 : text;
    float v[4];
    for (auto& f : v)
        f = std::strtof(p, &p);
    if (!list_cars(v[0], v[1], v[2], v[3] > 0.5f) || g_faults) {
        g_list_off = true;
        g_faults = 0;
        log_line(VISE_LOG_WARN, "nosee_flash_to_pass: reading the list of cars faulted; far cars are off until the game restarts");
        return;
    }
    static const char kName[] = "nosee_flash:scan_info";
    g_host->emit_event(g_host->ctx, vise_str_view_t{kName, sizeof(kName) - 1}, vise_str_view_t{g_list, std::strlen(g_list)},
                       VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

void VISE_CALL on_ask(void*, vise_str_view_t, vise_str_view_t payload)
{
    char text[200] = {};
    if (g_off || !g_host || !payload.data || payload.len < 8 || payload.len >= sizeof text)
        return;
    std::memcpy(text, payload.data, payload.len);
    char* p = text[0] == '"' ? text + 1 : text;
    uint32_t h[4];
    for (auto& v : h)
        v = static_cast<uint32_t>(std::strtoul(p, &p, 10));
    const float x = std::strtof(p, &p), y = std::strtof(p, &p);
    while (*p == ' ')
        p++;
    const bool keep = std::strncmp(p, "keep", 4) == 0;
    if (keep)
        p += 4;
    const bool own = std::strncmp(p, "own", 3) == 0;
    if (own)
        p += 3;
    const float metres = keep || own ? 0.0f : std::strtof(p, &p);
    const float boost = std::strtof(p, &p);
    const bool want = std::strtol(p, &p, 10) == 1;
    const float cap = std::strtof(p, &p);
    if (!(std::fabs(metres) <= 9.0f) || !(boost >= 0.6f && boost <= 2.0f) || !(cap >= 0.0f && cap <= 70.0f))
        return;
    char json[1400];
    const int s = work(h, x, y, keep, own, metres, boost, want, cap, json, sizeof json);
    if (s == 5 || g_faults > 3) {
        g_off = true;
        log_line(VISE_LOG_WARN, "nosee_flash_to_pass: reading a car's route faulted; off until the game restarts");
    }
    if (!want)
        return;
    if (s)
        std::snprintf(json, sizeof json, "{\"k\":\"%u-%u-%u-%u\",\"s\":%d}", h[0], h[1], h[2], h[3], s);
    static const char kName[] = "nosee_flash:route_info";
    g_host->emit_event(g_host->ctx, vise_str_view_t{kName, sizeof(kName) - 1}, vise_str_view_t{json, std::strlen(json)},
                       VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

void VISE_CALL on_lane(void*, vise_str_view_t, vise_str_view_t payload)
{
    char text[200] = {};
    if (g_off || !g_host || !payload.data || payload.len < 8 || payload.len >= sizeof text)
        return;
    std::memcpy(text, payload.data, payload.len);
    char* p = text[0] == '"' ? text + 1 : text;
    uint32_t h[4];
    for (auto& v : h)
        v = static_cast<uint32_t>(std::strtoul(p, &p, 10));
    const float x = std::strtof(p, &p), y = std::strtof(p, &p);
    const int side = static_cast<int>(std::strtol(p, &p, 10));
    const float lead = std::strtof(p, &p), length = std::strtof(p, &p), metres = std::strtof(p, &p);
    if (side < -1 || side > 1 || !(lead >= 0 && lead < 60) || !(length >= 10 && length < 250) || !(std::fabs(metres) <= 1.5f))
        return;
    Told told{};
    const int s = change(h, x, y, side, lead, length, metres, told);
    if (s == 5 || g_faults > 3) {
        g_off = true;
        log_line(VISE_LOG_WARN, "nosee_flash_to_pass: changing a car's lane faulted; off until the game restarts");
    }
    char json[200];
    std::snprintf(json, sizeof json, "{\"k\":\"%u-%u-%u-%u\",\"s\":%d,\"l\":%d,\"n\":%d,\"m\":%.0f}", h[0], h[1], h[2], h[3], s, told.lane, told.lanes, told.metres);
    static const char kName[] = "nosee_flash:lane_info";
    g_host->emit_event(g_host->ctx, vise_str_view_t{kName, sizeof(kName) - 1}, vise_str_view_t{json, std::strlen(json)},
                       VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

} // namespace

namespace {
vise_handle_t g_tick{};
// One copy of this in a game: with VISE and ViceHook both there it may be loaded twice, and both would steer. The mark goes with the copy that has it.
HANDLE g_only = nullptr;
bool alone()
{
    wchar_t n[64];
    swprintf_s(n, L"Local\\nosee_flash_to_pass_%lu", GetCurrentProcessId());
    g_only = CreateMutexW(nullptr, FALSE, n);
    if (!g_only || GetLastError() != ERROR_ALREADY_EXISTS) return true;
    CloseHandle(g_only), g_only = nullptr;
    return false;
}
// The ViceHook that loaded us, by where its functions are: VISE may bring a ViceHook.dll of its own, and both may be there.
HMODULE vicehook()
{
    HMODULE m = nullptr;
    const auto f = reinterpret_cast<LPCWSTR>(reinterpret_cast<uintptr_t>(g_host->register_tick));
    if (f && GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, f, &m) && m &&
        GetProcAddress(m, "scriptRegisterAdditionalThread")) return m;
    return GetModuleHandleW(L"vise_core.dll") ? nullptr : GetModuleHandleW(L"ViceHook.dll");
}
// ViceHook alone: whether the phone is out. The first question starts ViceHook's looking. VISE tells the script itself.
void tell_phone()
{
    using Ask = BOOL (*)();
    static Ask ask = nullptr;
    static bool looked = false, was = false;
    static ULONGLONG at = 0;
    if (!looked) {
        looked = true;
        if (const HMODULE m = vicehook()) ask = reinterpret_cast<Ask>(GetProcAddress(m, "phoneScreenOpen"));
    }
    if (!ask) return;
    const bool open = ask() != FALSE;
    const ULONGLONG t = GetTickCount64();
    if (open == was && at && t - at < 1000) return;
    was = open, at = t;
    static constexpr char kName[] = "nosee_flash:phone";
    const char* j = open ? "{\"open\":true}" : "{\"open\":false}";
    g_host->emit_event(g_host->ctx, vise_str_view_t{kName, sizeof(kName) - 1}, vise_str_view_t{j, std::strlen(j)}, VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

void VISE_CALL on_tick(void*, double)
{
    kolver::tick(g_host, "nosee_flash:pad");
    tell_phone();
}
} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    static const char kName[] = "nosee_flash_to_pass", kVersion[] = "2.4.1", kAuthor[] = "Nosee", kAsk[] = "nosee_flash:route", kScan[] = "nosee_flash:scan", kLane[] = "nosee_flash:lane";
    if (!host || !info || !vise_host_compatible(host))
        return VISE_ERR_ABI_MISMATCH;
    info->size = sizeof(vise_plugin_info_v1);
    info->abi_major = VISE_ABI_MAJOR;
    info->abi_minor = VISE_ABI_MINOR;
    info->name = vise_str_view_t{kName, sizeof(kName) - 1};
    info->version = vise_str_view_t{kVersion, sizeof(kVersion) - 1};
    info->author = vise_str_view_t{kAuthor, sizeof(kAuthor) - 1};
    if (host->size < offsetof(vise_host_api_v1, target_image) + sizeof(void*) || !host->target_image || !host->emit_event)
        return VISE_ERR_NOT_SUPPORTED;
    vise_target_image_info_v1 ti{};
    ti.size = sizeof ti;
    if (host->target_image(host->ctx, &ti) != VISE_OK)
        return VISE_ERR_NOT_SUPPORTED;
    const auto base = static_cast<uintptr_t>(ti.base_address);
    const auto pe = get<int32_t>(base + 0x3C);
    if (get<uint32_t>(base + pe + 8) != kBuildStamp)
        return VISE_ERR_NOT_SUPPORTED;
    g_host = host;
    g_image = base;
    for (const auto& k : {kResolve, kComponent, kFindTask, kShift, kToHandle, kSeats, kSeatsOf, kSitter, kMind, kLanesOn, kFromList, kRebuild}) {
        uint8_t start[8]{};
        if (!rd(base + k.rva, start, 8) || std::memcmp(start, k.start, 8) != 0) {
            log_line(VISE_LOG_WARN, "nosee_flash_to_pass: the game's code is not the known one; off");
            return VISE_ERR_NOT_SUPPORTED;
        }
    }
    if (!alone()) {
        log_line(VISE_LOG_WARN, "nosee_flash_to_pass: another copy runs already, this one stays off: keep the mod in one place only");
        return VISE_ERR_NOT_SUPPORTED;
    }
    host->subscribe_event(host->ctx, vise_str_view_t{kAsk, sizeof(kAsk) - 1}, &on_ask, nullptr, &g_sub);
    host->subscribe_event(host->ctx, vise_str_view_t{kScan, sizeof(kScan) - 1}, &on_scan, nullptr, &g_sub2);
    host->subscribe_event(host->ctx, vise_str_view_t{kLane, sizeof(kLane) - 1}, &on_lane, nullptr, &g_sub3);
    if (host->register_tick)
        host->register_tick(host->ctx, &on_tick, nullptr, &g_tick);
    log_line(VISE_LOG_INFO, "nosee_flash_to_pass: ready");
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (host && vise_handle_valid(g_tick) && host->unregister_tick)
        host->unregister_tick(host->ctx, g_tick);
    kolver::stop();
    if (host && vise_handle_valid(g_sub))
        host->unsubscribe_event(host->ctx, g_sub);
    if (host && vise_handle_valid(g_sub2))
        host->unsubscribe_event(host->ctx, g_sub2);
    if (host && vise_handle_valid(g_sub3))
        host->unsubscribe_event(host->ctx, g_sub3);
    if (g_only) CloseHandle(g_only), g_only = nullptr;
    g_host = nullptr;
}
