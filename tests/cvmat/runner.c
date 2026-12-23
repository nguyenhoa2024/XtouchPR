/* Runs one Lua file in the engine with the hosts of the test programs and prints its log. */
#define main main_of_procapi
#include "../procapi.c"
#undef main
#include "../mlhost.h"
int main(int argc,char**argv){ static char code[400000]; char out[4096]; FILE *f=argc>1?fopen(argv[1],"rb"):NULL; if(!f) return 2; size_t n=fread(code,1,sizeof code-1,f); code[n]=0; fclose(f); int rc=moc_auto_run(code,out,sizeof out); printf("rc=%d %s\n",rc,out); return rc; }
