@echo off
echo Installing yt-dlp for FlaMusic...
echo.

REM Check if Python is installed
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo Python is not installed or not in PATH.
    echo Please install Python from https://python.org/downloads/
    echo Make sure to check "Add Python to PATH" during installation.
    pause
    exit /b 1
)

echo Python found. Installing yt-dlp...
pip install --upgrade yt-dlp

REM Check if installation was successful
yt-dlp --version >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo Installation failed. Trying alternative method...
    echo.
    
    REM Try winget if available (Windows 10/11)
    winget install yt-dlp >nul 2>&1
    if %errorlevel% neq 0 (
        echo.
        echo Both pip and winget failed. Please try manual installation:
        echo 1. Download yt-dlp.exe from: https://github.com/yt-dlp/yt-dlp/releases
        echo 2. Place it in a folder that's in your PATH
        echo 3. Or add the folder to your PATH environment variable
        echo.
        pause
        exit /b 1
    )
)

echo.
echo yt-dlp installed successfully!
yt-dlp --version
echo.
echo FlaMusic can now download music from YouTube reliably.
echo You can close this window and restart your app.
pause
