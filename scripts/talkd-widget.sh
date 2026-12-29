#!/data/data/com.termux/files/usr/bin/bash
# Home-screen button for Termux:Widget: tap it, speak, and talkd acts and answers.
bash ~/serve_llm.sh >/dev/null
python ~/talkd.py --once
sleep 2
