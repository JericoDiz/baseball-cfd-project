from pybaseball import playerid_lookup, statcast_pitcher, cache
import pandas as pd

cache.enable()  # saves downloads so you don't re-query Baseball Savant

# 1. Find the player's MLBAM id
info = playerid_lookup("Wheeler", "Zack")
pid = info["key_mlbam"].iloc[0]

# 2. Pull every pitch they threw in a date range
df = statcast_pitcher("2026-03-25", "2026-09-27", pid)

# 3. Keep the columns you need
cols = ["pitch_type", "pitch_name", "release_speed", "release_spin_rate",
        "spin_axis", "release_pos_x", "release_pos_y", "release_pos_z",
        "release_extension", "vx0", "vy0", "vz0", "ax", "ay", "az",
        "pfx_x", "pfx_z", "plate_x", "plate_z"]
df = df[cols].dropna()

# 4. Median per pitch type
summary = df.groupby("pitch_name").median(numeric_only=True)
summary["count"] = df.groupby("pitch_name").size()
print(summary)

import numpy as np

r, D = 0.0366, 0.0732          # ball radius, diameter (m)
nu = 1.5e-5                    # air kinematic viscosity (m^2/s)

summary["release_speed_metric"] = summary["release_speed"] * 0.4470           # mph to m/s
summary["release_spin_rate_metric"] = summary["release_spin_rate"] * 2*np.pi/60   # rpm to rad/s

summary["Re"] = summary["release_speed_metric"] * D / nu
summary["spin_ratio"] = r * summary["release_spin_rate_metric"] / summary["release_speed_metric"]

active_spin = {
    "4-Seam Fastball": 0.87,
    "Curveball": 0.76,
    "Cutter": 0.42,
    "Sinker": 0.89,
    "Split-Finger": 0.94,
    "Sweeper": 0.61,
}

summary["active_spin"] = summary.index.map(active_spin)
summary["eff_spin_ratio"] = summary["spin_ratio"] * summary["active_spin"]

print(summary[["count", "release_speed","release_speed_metric", "release_spin_rate", "release_spin_rate_metric",
               "Re", "spin_ratio", "active_spin", "eff_spin_ratio"]].round(3))

summary.to_csv("pitch_table.csv")
