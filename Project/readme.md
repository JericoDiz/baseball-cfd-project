Baseball Aerodynamics with CFD: Zack Wheeler's Six Pitch Types

CFD course project, Temple University, Fall 2026.

Question

How do spin rate, spin axis and speed change the drag and Magnus (spin-induced) force on a baseball? I simulate the average 2026 Statcast release of each of Zack Wheeler's six pitches: 4-Seam Fastball, Curveball, Cutter, Sinker, Split-Finger and Sweeper.

Method

- **Solver:** SU2 8.6, steady incompressible RANS (`INC_RANS`) with the Spalart-Allmaras turbulence model.
- **Geometry:** smooth sphere, D = 0.0738 m (no seams, no roughness).
- **Mesh:** 790,004 tetrahedra (`mesh_sphere_3.su2`, surface size D/40), generated with Gmsh from `mesh/sphere.geo`.
- **Fluid:** rho = 1.225 kg/m^3, mu = 1.82e-5 Pa s. Mach is about 0.12, so incompressible flow is a reasonable assumption.
- **Spin:** applied as a moving wall (`SURFACE_MOVEMENT= MOVING_WALL`, `SURFACE_ROTATION_RATE`), not by rotating the mesh.
- **Solver settings:** CFL 25, 1000 iterations, FGMRES with ILU. All runs converged to within about 0.4% in CD, CL and CS between iterations 900 and 999. SU2 reports "Converged: No" because the residual target (-14) is never reached; this is expected.
- **Reynolds number** is not a solver input. It follows from speed and diameter: Re = rho U D / mu.

Mesh

- **Tool:** the geometry and mesh are defined in Gmsh (`mesh/sphere.geo`) and exported in SU2 format (`.su2`).
- **Geometry:** a sphere of diameter 0.0738 m (radius 0.0369 m) inside a larger 3D far-field domain. The sphere surface is the marker `sphere` (the moving, no-slip wall) and the outer boundary is the far field, where the incoming flow is set.
- **Element type:** unstructured tetrahedra, 790,004 cells in the final mesh. There are no prism or boundary-layer cells.
- **Sizing:** the element size on the sphere surface is set as a fraction of the diameter, D/40, and grows toward the far field. The mesh-study meshes use D/20, D/30 and D/40.
- **Resolution:** y+ on the surface ranges from about 1.8 to 71, so the near-wall region is not fully resolved (see Limitations).
- **Domain size, growth rate and refinement region:** [FILL IN from `sphere.geo`: domain extent in diameters, size at the far field, and any refinement box or distance field behind the ball.]
- **Regenerating:** `gmsh mesh/sphere.geo -3 -o mesh_sphere_3.su2`, after editing the surface size in the `.geo` file to D/20, D/30 or D/40. The `.su2` file is not stored in the repo.

From Statcast to a rotation vector

Inputs per pitch: release speed, spin rate, spin axis and active spin (the fraction of spin perpendicular to the flow; the rest is gyro spin).

Coordinates: flow along +x, up is +z, +y is toward the catcher's left. Backspin is +y, topspin is -y. Statcast spin axis 180 deg is pure backspin and 0 deg is pure topspin.

```
w_perp = w * active_spin
w_gyro = w * sqrt(1 - active_spin^2)
wx =  w_gyro
wy = -w_perp * cos(axis)
wz =  w_perp * sin(axis)
```

The sign of wz was checked with a test run: the 4-Seam gives a positive side force (arm-side for a right-handed pitcher).

`scripts/make_cases.py` reads `data/pitch_table.csv` and a template config (`configs/spin_back.cfg`) and writes one `case_<pitch>.cfg` per pitch.

Outputs

- CD: drag coefficient.
- CL: vertical lift coefficient.
- CS: side-force coefficient (positive = arm-side).
- Magnus coefficient = sqrt(CL^2 + CS^2). This is the quantity comparable to Nathan's CL.
- Spin factor S = r * w_perp / v, with w_perp = w * active_spin.

Results

| Pitch | Re | CD | CL (vertical) | CS (side) | Magnus coeff. | S |
|---|---|---|---|---|---|---|
| 4-Seam Fastball | 2.1160e5 | 0.4586 | +0.2020 | +0.1572 | 0.2560 | 0.1921 |
| Curveball | 1.7763e5 | 0.4667 | -0.2402 | -0.1543 | 0.2855 | 0.2325 |
| Cutter | 2.0206e5 | 0.3842 | +0.1811 | -0.0217 | 0.1824 | 0.1010 |
| Sinker | 2.1071e5 | 0.4578 | +0.1915 | +0.1635 | 0.2518 | 0.1862 |
| Split-Finger | 1.9428e5 | 0.4500 | +0.1151 | +0.1988 | 0.2297 | 0.1459 |
| Sweeper | 1.8074e5 | 0.4351 | -0.2214 | -0.1200 | 0.2518 | 0.1790 |

Figures (in `results/figures/`):

- `magnus_vs_nathan_csvS.png`: Magnus coefficient vs spin factor, overlaid on Nathan's measurements.
- Velocity-magnitude slices (4-Seam, Curveball): the wake is deflected opposite to the Magnus force.
- Pressure-coefficient slices (4-Seam, Curveball).

Findings

1. **Direction is right.** Backspin gives positive lift and topspin negative lift. The wake bends down behind the 4-Seam and up behind the Curveball. The side-force sign matches the sign of real horizontal movement (pfx_x): arm-side for the 4-Seam, Sinker and Split-Finger, glove-side for the Curveball and Sweeper. The Cutter has near-zero side force, consistent with its near-zero horizontal movement.
2. **Magnus magnitude is reasonable.** Compared at the same spin factor, the Magnus coefficients are within about 20% of Nathan's measured values (slightly high), and 20-30% above his fitted curve. Nathan's values were read by eye from his Fig. 5 (about +/-0.02).
3. **Drag is too high.** The 4-Seam CD of 0.4586 is about 33% above the measured Statcast 4-Seam mean of about 0.345 (Baseball Savant Drag Dashboard). The trend of CD rising with transverse spin agrees with measurements, but the slope here is steeper.
4. **Force direction for gyro-heavy pitches.** The CFD force is more vertical than the spin axis alone predicts (e.g. Curveball about 33 deg vs about 54 deg expected, Sweeper about 28 deg vs about 57 deg). The 4-Seam (about 38 deg) matches the Statcast movement angle (about 38.5 deg). The error grows with the gyro share of the spin. The cause is not isolated.

Checks

- **Mesh study (no spin, 4-Seam speed):** CD = 0.559, 0.464, 0.403 for D/20, D/30, D/40. Drag is still falling, so the solution is not mesh-independent. Pitches are therefore best compared with each other rather than read as absolute values.
- **Spin pair test:** pure backspin gave CD 0.5027 and CL +0.2756; pure topspin gave CD 0.5073 and CL -0.2798. The no-spin run has a CL bias of -0.126 (steady-RANS asymmetry), which cancels in a back/top pair (residual about -0.002).
- **Convergence:** see Method.

Limitations

- Steady RANS cannot resolve vortex shedding or unsteady wake motion.
- Smooth sphere: no seams or surface roughness.
- The mesh is not converged and has weak near-wall resolution (y+ about 1.8 to 71, no prism layers).
- Spalart-Allmaras treats the boundary layer as fully turbulent. A sphere at Re of about 2e5 is near the drag crisis, so the drag prediction is sensitive to this. The cause of the drag overprediction was not isolated.
- Spin and speed are fixed at the release values; real pitches slow down and the spin axis evolves.
- Only the average of each pitch type was simulated.

Future work

Unsteady simulations (URANS or LES), a finer mesh with near-wall layers, seam geometry, roughness, and a test of whether removing the gyro component changes the force direction of the Sweeper.

Repository layout

```
README.md
data/pitch_table.csv         Statcast averages and derived spin quantities
scripts/WheelerPitcherData.py  data download and processing
scripts/make_cases.py        writes one SU2 config per pitch
mesh/sphere.geo              Gmsh geometry (the .su2 mesh is not stored in the repo)
configs/spin_back.cfg        template config (pure backspin)
configs/case_*.cfg           the six pitch configs
results/results_table.csv    final coefficients
results/figures/             plots used in the presentation
```

Reproducing

```
gmsh mesh/sphere.geo -3 -o mesh_sphere_3.su2
python scripts/make_cases.py        # run from the folder containing pitch_table.csv and the template
SU2_CFD case_4seamfastball.cfg      # repeat for each case, one at a time
```

sReferences

- Nathan, A. M. (2008). The effect of spin on the flight of a baseball. *American Journal of Physics*, 76(2), 119-124.
- Baseball Savant, Drag Dashboard (4-Seam fastball drag coefficient distribution).
- Nathan, A. M. and Young, G., drag coefficient discussion, FanGraphs.
- Statcast pitch data via Baseball Savant (2026 season).
- SU2 8.6 documentation, https://su2code.github.io