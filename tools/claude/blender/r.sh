#!/bin/bash
# r.sh script.py args...
S=$1; shift
python3 -c "
import sys, runpy
sys.argv = ['x', '--'] + sys.argv[1:]
runpy.run_path('/home/claude/skins/tools/$S', run_name='__main__')
" "$@"
