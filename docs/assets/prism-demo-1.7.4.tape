# Prism — terminal demo, recorded with `shot` (bloodshot, a VHS port in Blood).
#   brew install pango libssh ffmpeg && git clone https://github.com/evalexpr/bloodshot.git
#   cd bloodshot && ~/.blood/toolchains/v0.0.19/blood build bloodshot.main -o shot
#   cd ~/CODE/istat/video && ~/CODE/SHOT-TERMINAL-RECORDER/shot prism-demo.tape
# Needs a `~/prism` symlink to the project (ln -sfn ~/CODE/istat ~/prism) so the paths stay on brand.
Output prism-demo-1.7.4.gif

Set Shell bash
Set Theme "Catppuccin Mocha"
Set FontFamily "Menlo"
Set FontSize 20
Set Width 1500
Set Height 840
Set Padding 28
Set Margin 18
Set MarginFill "#f4f5f7"
Set WindowBar Colorful
Set BorderRadius 14
Set TypingSpeed 26ms

Hide
Type@1ms "cd ~/prism; clear"
Enter
Sleep 300ms
Show

Sleep 500ms
Type "ls"
Sleep 200ms
Enter
Sleep 900ms
Type "./scripts/build.sh --install"
Sleep 250ms
Enter
Wait@60s
Sleep 1.8s
Type "PRISM_SELFTEST=1 ~/Applications/Prism.app/Contents/MacOS/prism | tail -3"
Sleep 200ms
Enter
Wait@20s
Sleep 2.2s
Type "clear"
Enter
Sleep 500ms
Type "PRISM_RENDER_DIR=/tmp/prism-render PRISM_RENDER_DELAY=1.5 ~/Applications/Prism.app/Contents/MacOS/prism"
Sleep 200ms
Enter
Wait@20s
Sleep 900ms
Type "ls /tmp/prism-render | wc -l"
Sleep 200ms
Enter
Sleep 900ms
Type "ls /tmp/prism-render"
Sleep 200ms
Enter
Sleep 1600ms
Type "open ~/Applications/Prism.app && echo 'Prism is in your menu bar.'"
Sleep 250ms
Enter
Sleep 2400ms

Hide
Type@1ms "clear"
Enter
Wait
