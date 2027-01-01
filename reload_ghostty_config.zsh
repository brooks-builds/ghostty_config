#! /bin/zsh
ID=$(ps A | rg -v rg | rg -v $0 | rg  ghostty | awk '{print $1}')
kill -USR2 "$ID"
