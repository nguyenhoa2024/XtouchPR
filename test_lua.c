#include "iOS/Bridge.h"
#include <assert.h>
#include <string.h>
int main(void){
 char out[256];
 assert(!moc_run("return (text:gsub('%s+', ' '))","Mộc   123",out,sizeof out));
 assert(!strcmp(out,"Mộc 123"));
 assert(moc_run("while true do end","",out,sizeof out));
 assert(moc_run("return os.execute('')","",out,sizeof out));
 assert(moc_run("return loadfile('')","",out,sizeof out));
 assert(moc_run("local a='x'; while true do a=a..a end","",out,sizeof out));
 assert(moc_run("return 'bad","",out,sizeof out));
 assert(!moc_run("return text:match('%d+') or ''","Mộc 123",out,sizeof out));
 assert(!strcmp(out,"123"));
}
