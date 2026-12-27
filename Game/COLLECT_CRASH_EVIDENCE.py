"""Read-only Windows crash evidence. No Studio/Ollama launch, driver or registry changes, or network access."""
import os, re, subprocess, sys
from pathlib import Path
from datetime import datetime, timedelta, timezone
ROOT=Path(__file__).resolve().parent
OUT=ROOT/'HK269_CRASH_EVIDENCE.txt'
MATCH=re.compile(r'0x887a000[567]|device (?:removed|hung|reset)|DXGI|D3D11|D3D12|Vulkan|graphics device|GPU (?:memory|crash|hang|reset|error)|out of (?:video )?memory|LiveKernelEvent|TDR|nvlddmkm|amdkmdag|igfx',re.I)
SECRET=re.compile(r'(?i)(?:bearer\s+\S+|https?://\S+|(?:token|apikey|api_key|authorization|password)\s*[:=]\s*\S+)')
def sanitize(text):
    home=str(Path.home())
    if home and home!='.':text=re.sub(re.escape(home),'<USER_HOME>',text,flags=re.I)
    text=re.sub(r'(?i)[A-Z]:[\\/]Users[\\/][^\\/\s]+','<USER_HOME>',text)
    return SECRET.sub('<REDACTED>',text)
def powershell(command):
    try:
        result=subprocess.run(['powershell.exe','-NoProfile','-NonInteractive','-Command',command],capture_output=True,timeout=30,check=False)
        data=(result.stdout+result.stderr).decode('utf-8',errors='replace')
        return sanitize(data)[:32000] or '[No data returned]'
    except (OSError,subprocess.TimeoutExpired) as e:return f'[Unavailable: {type(e).__name__}]'
def matched_logs(directory,now=None):
    now=now or datetime.now(timezone.utc)
    if not directory.is_dir():return '[Roblox log directory not found]'
    files=[]
    for p in directory.glob('*.log'):
        try:
            if now.timestamp()-p.stat().st_mtime <= 7*86400:files.append(p)
        except OSError:pass
    rows=[]
    for p in sorted(files,key=lambda p:p.stat().st_mtime,reverse=True)[:8]:
        try:
            with p.open('rb') as f:
                f.seek(max(0,p.stat().st_size-1024*1024));raw=f.read(1024*1024).decode('utf-8',errors='replace')
            hits=[sanitize(line)[:500] for line in raw.splitlines() if MATCH.search(line)][-35:]
            if hits:rows.append(p.name+'\n'+'\n'.join(hits))
        except OSError:continue
    return '\n\n'.join(rows) or '[No matching recent log entries in bounded tail samples]'
def collect():
    if os.name!='nt':raise RuntimeError('Run this collector on the affected Windows laptop; no game will be launched.')
    prefix="$ErrorActionPreference='Continue'; [Console]::OutputEncoding=[Text.UTF8Encoding]::new(); "
    system=powershell(prefix+"Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,DriverDate,AdapterRAM,Status | Format-List | Out-String; Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,TotalVisibleMemorySize,FreePhysicalMemory | Format-List | Out-String")
    events=powershell(prefix+"$since=(Get-Date).AddDays(-3); Get-WinEvent -FilterHashtable @{LogName='System';StartTime=$since} -MaxEvents 3000 -ErrorAction SilentlyContinue | Where-Object {$_.Id -in 41,4101,6008,1001 -or $_.ProviderName -match 'Display|nvlddmkm|amdkmdag|igfx|WHEA-Logger|DxgKrnl'} | Select-Object -First 35 TimeCreated,Id,ProviderName,Message | Format-List | Out-String")
    app=powershell(prefix+"$since=(Get-Date).AddDays(-3); Get-WinEvent -FilterHashtable @{LogName='Application';StartTime=$since;Id=1000,1001,1002} -MaxEvents 500 -ErrorAction SilentlyContinue | Where-Object {$_.Message -match 'RobloxStudio|LiveKernelEvent|Ollama|DXGI|D3D'} | Select-Object -First 20 TimeCreated,Id,ProviderName,Message | Format-List | Out-String")
    local=Path(os.environ.get('LOCALAPPDATA',''))/'Roblox'/'logs'
    report='HEELKAWN HK269 CRASH EVIDENCE (read-only)\nUTC: '+datetime.now(timezone.utc).isoformat()+'\nNo workload started. Log absence is not proof of stability. AdapterRAM can be inaccurate on modern GPUs. Review before sharing.\n\nGRAPHICS / OS\n'+system+'\n\nSYSTEM EVENTS\n'+events+'\n\nAPPLICATION EVENTS\n'+app+'\n\nROBLOX LOG MATCHES\n'+matched_logs(local)+'\n'
    OUT.write_text(report,encoding='utf-8');print('Saved:',OUT,'\nReview the report before sharing. No game or model was started.')
if __name__=='__main__':
    try:collect()
    except Exception as e:print('Collection unavailable:',e);sys.exit(1)
