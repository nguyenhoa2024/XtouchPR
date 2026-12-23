/* Imitation of the iOS side of iOS/VpnControl.c for tests/handbook.c: the list of the test phone and a few more. A tunnel connects and closes after two looks at its state.
   "Broken" never starts, "Locked" cannot be saved, and saving "Lazy" does not take the tick away from the others. */
static struct { char id[37]; char name[80]; int vpn, enabled, grade, state, looks; } fake[16] = {
    {"4E2BF411-0000-4000-8000-000000000001", "com.apple.preferences.networkprivacy", 0, 0, 2, 0, 0},
    {"5DFCE3B1-0000-4000-8000-000000000002", "Shadowrocket", 1, 1, 1, VPN_DISCONNECTED, 0},
    {"7A000000-0000-4000-8000-000000000003", "Office", 1, 0, 1, VPN_DISCONNECTED, 0},
    {"8B000000-0000-4000-8000-000000000004", "7A000000-0000-4000-8000-000000000003", 1, 0, 1, VPN_DISCONNECTED, 0},
    {"9C000000-0000-4000-8000-000000000005", "Broken", 1, 0, 1, VPN_DISCONNECTED, 0},
    {"A1000000-0000-4000-8000-000000000006", "Locked", 1, 0, 1, VPN_DISCONNECTED, 0},
    {"B2000000-0000-4000-8000-000000000007", "Lazy \"q\"", 1, 0, 1, VPN_DISCONNECTED, 0},
    {"C3000000-0000-4000-8000-000000000008", "Personal", 1, 0, 2, VPN_DISCONNECTED, 0} };
static int fake_n = 8;
static int fake_at(const char *id){ for(int i = 0; i < fake_n; i++) if(!strcmp(fake[i].id, id)) return i; return -1; }
static int sys_load(Job *j, Conf **list, int *count){
    if(getenv("VPN_REFUSED")) return fail(j, "iOS từ chối: refused");
    Conf *l = calloc((size_t)fake_n + 1, sizeof *l); if(!l) return fail(j, "memory");
    for(int i = 0; i < fake_n; i++){ memcpy(l[i].id, fake[i].id, 37); l[i].name = strdup(fake[i].name); l[i].vpn = fake[i].vpn; l[i].enabled = fake[i].enabled; l[i].grade = fake[i].grade; }
    qsort(l, (size_t)fake_n, sizeof *l, by_id); *list = l; *count = fake_n; return 0;
}
static void sys_release(void *object){ (void)object; }
static int sys_state(Job *j, const Conf *c){
    int i = fake_at(c->id); if(i < 0){ fail(j, "gone"); return -1; }
    if((fake[i].state == VPN_CONNECTING || fake[i].state == VPN_DISCONNECTING) && ++fake[i].looks > 2){ fake[i].looks = 0; fake[i].state = fake[i].state == VPN_CONNECTING ? VPN_CONNECTED : VPN_DISCONNECTED; }
    return fake[i].state;
}
static int sys_start(Job *j, const Conf *c){ (void)j; int i = fake_at(c->id); if(fake[i].enabled && strcmp(c->name, "Broken") && fake[i].state == VPN_DISCONNECTED) fake[i].state = VPN_CONNECTING; return 0; }
static int sys_stop(Job *j, const Conf *c){ (void)j; fake[fake_at(c->id)].state = VPN_DISCONNECTING; return 0; }
static int sys_enable(Job *j, const Conf *c, int on){
    int at = fake_at(c->id); if(!strcmp(c->name, "Locked")) return fail(j, "iOS từ chối: locked");
    for(int i = 0; on && i < fake_n; i++) if(fake[i].grade == c->grade && strncmp(c->name, "Lazy", 4)) fake[i].enabled = 0;
    fake[at].enabled = on; return 0;
}
static int sys_remove(Job *j, const Conf *c){ (void)j; int i = fake_at(c->id); memmove(fake + i, fake + i + 1, (size_t)(fake_n - i - 1) * sizeof *fake); fake_n--; return 0; }
static int sys_add(Job *j, const char *name, void *protocol, char id[37]){
    (void)protocol; if(fake_n == 16) return fail(j, "full");
    memset(fake + fake_n, 0, sizeof *fake); snprintf(fake[fake_n].id, 37, "D4000000-0000-4000-8000-%012d", fake_n); snprintf(fake[fake_n].name, sizeof fake->name, "%s", name); fake[fake_n].vpn = fake[fake_n].grade = 1; fake[fake_n].state = VPN_DISCONNECTED;
    memcpy(id, fake[fake_n++].id, 37); return 0;
}
