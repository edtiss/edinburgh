@echo off
rem Rebuilds the website with your wording from the "words" folder, then asks before publishing. @edtiss
cd /d "%~dp0"
set "QUARTO_R=C:\Program Files\R\R-4.6.2\bin"
set "QUARTO=C:\Program Files\RStudio\resources\app\bin\quarto\bin\quarto.exe"

echo Fetching the latest version of the site...
git pull --ff-only || goto failed

echo Rebuilding the pages. This takes a few minutes...
if exist _freeze\projects rmdir /s /q _freeze\projects
"%QUARTO%" render || goto failed

echo.
echo Built. To look before publishing, open docs\index.html
echo.
set "ok=n"
set /p ok=Publish to the live website now? Type y and press Enter:
if /i not "%ok%"=="y" (echo Not published. Your changes are still saved here. & pause & exit /b)

git add -A words docs _freeze index.qmd about.qmd sources.qmd projects || goto failed
git commit -m "Update wording" || goto failed
git push || goto failed
echo Published. The live site updates in a couple of minutes.
pause
exit /b

:failed
echo.
echo Something went wrong, so nothing was published. Send Claude a photo of this window.
pause
