#!bash

if [ -f .env ]
then
  . .env
fi


git pull
export BIN="/Applications/Godot.app/Contents/MacOS/Godot"
echo $BIN godot/project.godot
"$BIN" --verbose godot/project.godot
