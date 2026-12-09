@echo off
setlocal
set "PATH=C:\msys64\mingw64\bin;C:\msys64\ucrt64\bin;%PATH%"
where cl >nul 2>&1
if not errorlevel 1 goto build
where dlltool >nul 2>&1
if not errorlevel 1 goto build

echo Nenhum compilador C++ (MSVC ou MinGW) encontrado. Instalando Visual Studio Build Tools...
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
echo Reabra o terminal apos a instalacao e execute build-windows.cmd novamente.
pause
exit /b 1

:build
cd /d "%~dp0agent"
echo Compilando RemoteDeskIT Agent (release)...
cargo build --release
if errorlevel 1 goto fail
echo Build concluido: target\release\ag-remotedesk-agent.exe
pause
exit /b 0

:fail
echo Falha na compilacao!
pause
exit /b 1
