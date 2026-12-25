@echo off
rem Build the complete Java 11 backend against Stata's real SFI API.
rem Usage: build.bat ["C:\Program Files\Stata18\utilities\jar\sfi-api.jar"]
rem Without an argument (or SFI_JAR) the newest Stata below Program Files is used.
setlocal
set "HERE=%~dp0"
set "SFI=%~1"
if "%SFI%"=="" set "SFI=%SFI_JAR%"
if "%SFI%"=="" for /d %%D in ("%ProgramFiles%\Stata*") do if exist "%%~D\utilities\jar\sfi-api.jar" set "SFI=%%~D\utilities\jar\sfi-api.jar"
if "%SFI%"=="" (
  echo ERROR: supply your Stata sfi-api.jar. In Stata: display c^(sysdir_stata^)
  exit /b 1
)
if not exist "%SFI%" (
  echo ERROR: SFI jar not found at "%SFI%".
  exit /b 1
)
rem Stata's own Java holds the compiler but no javac launcher: use it when PATH has no JDK.
set "JAVA=java"
set "JAVAC=javac"
where javac >nul 2>nul
if not errorlevel 1 goto compiler_found
for %%F in ("%SFI%") do set "UTIL=%%~dpF.."
for /d %%P in ("%UTIL%\java\*") do for /d %%J in ("%%~P\*") do if exist "%%~J\bin\java.exe" set "JAVA=%%~J\bin\java.exe"
if "%JAVA%"=="java" (
  echo ERROR: install JDK 11 or newer and put javac and java on PATH.
  exit /b 1
)
set JAVAC="%JAVA%" -m jdk.compiler/com.sun.tools.javac.Main
:compiler_found
set "OUT=%HERE%build\classes"
set "TOOL=%HERE%build\tools"
set "DIST=%HERE%dist"
if exist "%OUT%" rmdir /s /q "%OUT%"
if exist "%TOOL%" rmdir /s /q "%TOOL%"
mkdir "%OUT%"
mkdir "%TOOL%"
if not exist "%DIST%" mkdir "%DIST%"
rem A list file, because only the javac launcher expands *.java.
pushd "%HERE%src"
(for %%F in (org\worldbank\suso\*.java) do @echo org/worldbank/suso/%%~nxF)>"%TOOL%\sources.txt"
%JAVAC% --release 11 -Xlint:all -cp "%SFI%" -d "%OUT%" "@%TOOL%\sources.txt"
if errorlevel 1 exit /b 1
popd
%JAVAC% --release 11 -d "%TOOL%" "%HERE%tools\BuildJar.java"
if errorlevel 1 exit /b 1
"%JAVA%" -cp "%TOOL%" BuildJar "%OUT%" "%DIST%\suso.jar"
if errorlevel 1 exit /b 1
echo Built %DIST%\suso.jar ^(SuSo classes only; SFI remains supplied by Stata^).
endlocal
