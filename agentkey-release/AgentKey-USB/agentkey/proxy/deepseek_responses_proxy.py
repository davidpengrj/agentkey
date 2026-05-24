#!/usr/bin/env python3
import os
import runpy
from pathlib import Path

os.environ.setdefault("AGENTKEY_PROVIDER", "deepseek")
os.environ.setdefault("AGENTKEY_API_BASE_URL", os.environ.get("DEEPSEEK_BASE_URL", "https://api.deepseek.com/v1"))
os.environ.setdefault("AGENTKEY_API_KEY", os.environ.get("DEEPSEEK_API_KEY", ""))
os.environ.setdefault("AGENTKEY_MODEL", os.environ.get("DEEPSEEK_MODEL", "deepseek-v4-flash"))

runpy.run_path(str(Path(__file__).with_name("responses_gateway.py")), run_name="__main__")
