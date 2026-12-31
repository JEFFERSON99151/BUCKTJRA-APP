#!/data/data/com.termux/files/usr/bin/bash
cd ~/BUCKTJRA-APP/BUCKTJRA-APP
if ! pgrep -f "termux_bridge.py" > /dev/null; then
  nohup python3 termux_node/termux_bridge.py > termux_node/bridge.log 2>&1 &
fi
