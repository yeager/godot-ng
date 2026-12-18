from pathlib import Path
import subprocess,os,argparse
parser=argparse.ArgumentParser(description="Compile the actual cache replacement method against a minimal path adapter and Win32. This is not an engine integration test.")
parser.add_argument("--compiler",required=True)
parser.add_argument("--output-dir",type=Path,required=True)
parser.add_argument("--wine")
parser.add_argument("--wineserver")
args=parser.parse_args()
if args.wine and not args.wineserver:parser.error("--wine requires --wineserver so the isolated prefix can be stopped")
engine_root=Path(__file__).resolve().parents[2]
source=(engine_root/'drivers/windows/dir_access_windows.cpp').read_text()
a=source.index('Error DirAccessWindows::replace_file(');b=source.index('\nError DirAccessWindows::remove(',a)
method=source[a:b]
code=r'''
#include <windows.h>
#include <string>
#include <cstdio>
#include <cassert>
class String {
 std::wstring value;
 public:
 String(const wchar_t *s):value(s){}
 const String &utf16()const{return *this;}
 const wchar_t *get_data()const{return value.c_str();}
};
using Char16String=String;
enum Error { OK, FAILED };
class DirAccessWindows {
 String fix_path(String path)const{return path;}
 public: Error replace_file(String, String);
};
'''+method+r'''
void write_file(const wchar_t *p,char value){
 HANDLE h=CreateFileW(p,GENERIC_WRITE,FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE,nullptr,CREATE_ALWAYS,0,nullptr);
 assert(h!=INVALID_HANDLE_VALUE);
 char data[4096]; for(char &c:data)c=value;
 DWORD written=0;assert(WriteFile(h,data,sizeof(data),&written,nullptr)&&written==sizeof(data));CloseHandle(h);
}
void check_file(const wchar_t *p,char value){
 HANDLE h=CreateFileW(p,GENERIC_READ,FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE,nullptr,OPEN_EXISTING,0,nullptr);
 assert(h!=INVALID_HANDLE_VALUE);char data[4096];DWORD read=0;assert(ReadFile(h,data,sizeof(data),&read,nullptr)&&read==sizeof(data));
 for(char c:data)assert(c==value);CloseHandle(h);
}
int main(){
 puts("PROBE entered main");fflush(stdout);
 const wchar_t *destination=L"shader-cache-\u00e5.cache";
 const wchar_t *temporary=L"shader-cache-\u00e5.cache.tmp";
 DeleteFileW(destination);DeleteFileW(temporary);
 DirAccessWindows access;
 write_file(temporary,'A');assert(access.replace_file(temporary,destination)==OK);check_file(destination,'A');
 puts("PROBE first publication verified");fflush(stdout);
 for(int i=0;i<2000;i++){
  const char value=(i%2)?'A':'B';write_file(temporary,value);
  assert(access.replace_file(temporary,destination)==OK);check_file(destination,value);
  assert(GetFileAttributesW(temporary)==INVALID_FILE_ATTRIBUTES);
  if(i%200==199){printf("PROBE replacements %d\n",i+1);fflush(stdout);}
 }
 puts("PROBE replacement loop verified");fflush(stdout);
 HANDLE denied=CreateFileW(destination,GENERIC_READ,FILE_SHARE_READ,nullptr,OPEN_EXISTING,0,nullptr);
 assert(denied!=INVALID_HANDLE_VALUE);write_file(temporary,'C');
 assert(access.replace_file(temporary,destination)==FAILED);check_file(destination,'A');check_file(temporary,'C');
 CloseHandle(denied);
 assert(access.replace_file(temporary,destination)==OK);check_file(destination,'C');
 assert(access.replace_file(L"missing.cache.tmp",destination)==FAILED);check_file(destination,'C');
 DeleteFileW(destination);DeleteFileW(temporary);
 puts("Cache replacement API passed first publication, 2000 Unicode-path replacements, sharing-denied old-file preservation, retry and missing-source preservation.");
}
'''
root=args.output_dir.resolve()
root.mkdir(parents=True,exist_ok=True)
cpp=root/'cache-replace-probe.cpp';cpp.write_text(code)
compiler=args.compiler
subprocess.run([str(compiler),'-std=c++17','-static',str(cpp),'-o',str(root/'cache-replace-probe.exe')],check=True)
if not args.wine:
 print('Probe compiled. Run cache-replace-probe.exe on Windows from its output directory.')
 raise SystemExit(0)
env=dict(os.environ,WINEPREFIX=str(root/'wine-prefix'),WINEDEBUG='+timestamp,err+all,warn+module',WINEDLLOVERRIDES='winemenubuilder.exe=d;mscoree,mshtml=')
try:
 with (root/'wine.log').open('w') as f:
  result=subprocess.run(['timeout','90',args.wine,str(root/'cache-replace-probe.exe')],cwd=root,env=env,stdout=f,stderr=subprocess.STDOUT)
 print('Wine probe exit',result.returncode)
 print((root/'wine.log').read_text())
finally:
 subprocess.run([args.wineserver,'-k'],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
