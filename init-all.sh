#!/bin/bash

sudo docker network create frontend 2> /dev/null
# Frigate has ports without a login, so only Home Assistant and Mosquitto
# (cameras) and Caddy (cameras_web) share a network with it.
sudo docker network create cameras 2> /dev/null
sudo docker network create cameras_web 2> /dev/null
sudo find . -name "init.sh" -exec {} \;
