#!/bin/bash

# 1. Iniciar aplicaciones pesadas en segundo plano. 
# Las reglas nativas de Hyprland las enviarán automáticamente a sus escritorios (1, 2 y 3).
flatpak run com.spotify.Client &
flatpak run com.brave.Browser &
antigravity &

# 2. Viajar inmediatamente al Escritorio 4 y lanzar las terminales con diseño Hacker
hyprctl dispatch workspace 4
sleep 0.5

# Terminal 1: Matrix (cmatrix)
hyprctl dispatch exec "[workspace 4] kitty -- cmatrix -abs"
sleep 0.4

# Terminal 2: CAVA (Visualizador de Música)
hyprctl dispatch exec "[workspace 4] kitty -- cava"
sleep 0.4

# Terminal 3: Reloj Digital (figlet)
hyprctl dispatch exec "[workspace 4] kitty -- bash -c 'while true; do clear; date \"+%I:%M:%S %p\" | figlet -c; sleep 1; done'"


