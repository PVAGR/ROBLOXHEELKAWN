"""Read-only recovery snapshot. Does not launch Studio, Ollama, or a GPU workload."""
import os,sys
from pathlib import Path
from datetime import datetime,timezone
from COLLECT_CRASH_EVIDENCE import powershell
ROOT=Path(__file__).resolve().parent
PREFIX="$ErrorActionPreference='Continue'; [Console]::OutputEncoding=[Text.UTF8Encoding]::new(); "
COMMANDS={
 'Laptop / driver': "Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer,Model | Format-List | Out-String; Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,DriverDate,Status | Format-List | Out-String",
 'Relevant running processes': "Get-Process | Where-Object {$_.ProcessName -match 'Roblox|ollama|llama-server'} | Select-Object ProcessName,Id | Format-Table -AutoSize | Out-String",
 'Recent graphics events (last 24 hours)': "$since=(Get-Date).AddDays(-1); Get-WinEvent -FilterHashtable @{LogName='System';StartTime=$since} -MaxEvents 3000 -ErrorAction SilentlyContinue | Where-Object {$_.ProviderName -match 'nvlddmkm|Display|DxgKrnl|WHEA-Logger'} | Select-Object -First 30 TimeCreated,Id,ProviderName | Format-Table -AutoSize | Out-String",
}
def main():
    if os.name!='nt':raise RuntimeError('Run only on Windows; no game will start.')
    report='HK270 READ-ONLY RECOVERY SNAPSHOT\n'+datetime.now(timezone.utc).isoformat()+'\nThis report is NOT a stability clearance. No workload started.\n'
    for label,command in COMMANDS.items():report+='\n'+label+'\n'+powershell(PREFIX+command)+'\n'
    out=ROOT/'HK270_RECOVERY_SNAPSHOT.txt';out.write_text(report,encoding='utf-8');print(report);print('Saved:',out)
if __name__=='__main__':
    try:main()
    except Exception as e:print(e);sys.exit(1)
