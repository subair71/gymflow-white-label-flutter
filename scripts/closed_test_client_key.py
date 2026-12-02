"""Read the registered closed-test Android client's Firebase key from stdin."""

import json
import re
import sys

config = json.load(sys.stdin)
project = config["project_info"]
if (project["project_id"], str(project["project_number"])) != (
    "gymflow-closed-testing", "310703240883"
):
    sys.exit("Expected google-services.json from GymFlow Closed Testing.")

for client in config["client"]:
    info = client["client_info"]
    if (
        info.get("mobilesdk_app_id") == "1:310703240883:android:13ee8b9443839c3244e2c6"
        and info.get("android_client_info", {}).get("package_name")
        == "com.gymflow.gymflow_white_label"
    ):
        for entry in client.get("api_key", []):
            key = entry.get("current_key", "")
            if re.fullmatch(r"AIza[0-9A-Za-z_-]{35}", key):
                print(key)
                sys.exit(0)
sys.exit("The registered GymFlow test Android client or its Firebase key is missing.")
