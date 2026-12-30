#!/bin/sh
# Opens the project in the Godot editor and shows the Level Editor panel.

if [ ! -d ".git" ]; then
    echo "This script must be run from the root of the repository."
    exit 1
fi

if [ -x "$(command -v godot)" ]; then
    echo "Godot is already installed."
else
    echo "ERROR: Godot is not installed. Please install it and add it to your PATH. Exiting."
    exit 1
fi

# The environment variable STR_LEVEL_EDITOR is used in the project to determine
#   whether to show the Level Editor panel by default.
STR_LEVEL_EDITOR=1 godot -e --path .
