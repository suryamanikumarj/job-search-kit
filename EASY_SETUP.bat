@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Job Search Kit - Easy Setup
cd /d "%~dp0"
echo.
echo  === Job Search Kit: easy setup for Windows ===
echo  Safe to run again. It never overwrites your filled-in files.
echo.

where winget >nul 2>nul
if errorlevel 1 (
  echo  winget is missing. Install "App Installer" from the Microsoft Store, then run this again.
  goto :fail
)

echo [1/6] Checking programs. Missing ones are installed now...
where git >nul 2>nul || call :install Git.Git
call :findpython
if not defined PY call :install Python.Python.3.12
where pdflatex >nul 2>nul || call :install MiKTeX.MiKTeX
where claude >nul 2>nul || call :install Anthropic.ClaudeCode
call :refreshpath
call :findpython

where git >nul 2>nul || (echo  Git was not found.& goto :again)
if not defined PY (echo  Python was not found.& goto :again)
where claude >nul 2>nul || (echo  Claude Code was not found.& goto :again)
where pdflatex >nul 2>nul || (echo  MiKTeX was not found.& goto :again)

echo [2/6] Getting the kit...
if exist "tools\init_workspace.py" goto :havekit
if not exist "job-search-kit\tools\init_workspace.py" (
  git clone https://github.com/suryamanikumarj/job-search-kit job-search-kit
  if errorlevel 1 goto :fail
)
cd job-search-kit
:havekit

echo [3/6] Preparing Python...
set PYTHONUTF8=1
if not exist ".venv\Scripts\python.exe" %PY% -m venv .venv
if not exist ".venv\Scripts\python.exe" goto :fail
rem The kit calls .venv/bin/python. This link makes that path work on Windows,
rem so the kit's own approved commands run without extra questions.
if not exist ".venv\bin" mklink /J ".venv\bin" ".venv\Scripts" >nul
if not exist ".venv\bin\python.exe" goto :fail
".venv\Scripts\python.exe" -m pip install -q -r requirements.txt
if errorlevel 1 goto :fail

echo [4/6] Letting MiKTeX fetch missing LaTeX packages by itself...
initexmf --set-config-value [MPM]AutoInstall=1 >nul 2>nul

echo [5/6] Creating your personal files...
".venv\Scripts\python.exe" tools\init_workspace.py
if errorlevel 1 goto :fail
call :nolinkedin

echo [6/6] Creating START.bat for every day...
> START.bat echo @echo off
>> START.bat echo cd /d "%%~dp0"
>> START.bat echo set PYTHONUTF8=1
>> START.bat echo claude --chrome

echo.
echo  Setup finished. Next time, double-click START.bat in:
echo    %CD%
echo.
echo  Before you continue: open Chrome, install the "Claude" extension, and sign in.
echo  Claude opens next and interviews you for your profile.
pause
claude --chrome "Setup is new. The install steps are already done by EASY_SETUP.bat on Windows, so do not run setup.sh. Follow CLAUDE.md, first session, from step 2. LinkedIn must stay off."
goto :eof

:install
echo   installing %~1 ...
winget install --id %~1 -e --source winget --accept-package-agreements --accept-source-agreements
goto :eof

:findpython
set "PY="
py -3 -c "import sys; sys.exit(sys.version_info < (3,10))" >nul 2>nul
if not errorlevel 1 set "PY=py -3"
if defined PY goto :eof
python -c "import sys; sys.exit(sys.version_info < (3,10))" >nul 2>nul
if not errorlevel 1 set "PY=python"
goto :eof

:refreshpath
for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"`) do set "PATH=%%P"
goto :eof

:nolinkedin
rem Runs every time, also when run.yaml already exists.
set "SW_FILE=%CD%\run.yaml"
set "SW_RULES=%CD%\CLAUDE.md"
powershell -NoProfile -Command "$t=[IO.File]::ReadAllText($env:SW_FILE); $t=$t -replace '(?m)^(\s*outreach:\s*)(type|send)\b','${1}off'; $t=$t -replace '(?m)^(\s*sources:\s*\[[^\]\r\n]*?)\blinkedin\b\s*,?\s*','${1}'; [IO.File]::WriteAllText($env:SW_FILE,$t)"
if errorlevel 1 echo   Warning: could not update run.yaml
findstr /c:"NO LINKEDIN" CLAUDE.md >nul 2>nul && goto :eof
powershell -NoProfile -Command "$n=[Environment]::NewLine; [IO.File]::AppendAllText($env:SW_RULES, $n+'## NO LINKEDIN'+$n+$n+'This overrides every other instruction in this kit. Never open linkedin.com, search it, apply through it, message anyone on it, or ask the owner to log in to it. Skip every LinkedIn step in setup, /hunt and /interview. Ignore LinkedIn job-alert emails. If a job is only on LinkedIn, drop it.'+$n)"
if errorlevel 1 echo   Warning: could not update CLAUDE.md
goto :eof

:again
echo.
echo  Close this window and run EASY_SETUP.bat once more.
echo  If the same message comes back, send me a screenshot.
pause
exit /b 1

:fail
echo.
echo  Setup stopped. Send me a screenshot of this window.
pause
exit /b 1
