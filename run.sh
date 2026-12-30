#!/bin/sh
# Runs the game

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

godot --path .
