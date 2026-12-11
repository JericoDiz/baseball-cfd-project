SetFactory("OpenCASCADE");

D = 0.0738;          // ball diameter (m) averaged from 7.28 to 7.48 cm
R = D/2;
Lup = 10*D;          // distance upstream of the ball
Ldown = 20*D;        // distance downstream (room for the wake)
W = 8*D;             // half-width of the box

Box(1) = {-Lup, -W, -W, Lup+Ldown, 2*W, 2*W};
Sphere(2) = {0, 0, 0, R};
BooleanDifference(3) = { Volume{1}; Delete; }{ Volume{2}; Delete; };

eps = 1e-6;
inlet[]  = Surface In BoundingBox{-Lup-eps, -W-eps, -W-eps, -Lup+eps, W+eps, W+eps};
outlet[] = Surface In BoundingBox{Ldown-eps, -W-eps, -W-eps, Ldown+eps, W+eps, W+eps};
ball[]   = Surface In BoundingBox{-R-eps, -R-eps, -R-eps, R+eps, R+eps, R+eps};
side1[]  = Surface In BoundingBox{-Lup-eps, -W-eps, -W-eps, Ldown+eps, -W+eps, W+eps};
side2[]  = Surface In BoundingBox{-Lup-eps,  W-eps, -W-eps, Ldown+eps,  W+eps, W+eps};
side3[]  = Surface In BoundingBox{-Lup-eps, -W-eps, -W-eps, Ldown+eps, W+eps, -W+eps};
side4[]  = Surface In BoundingBox{-Lup-eps, -W-eps,  W-eps, Ldown+eps, W+eps,  W+eps};

Physical Surface("sphere")   = {ball[]};
Physical Surface("inlet")    = {inlet[]};
Physical Surface("outlet")   = {outlet[]};
Physical Surface("farfield") = {side1[], side2[], side3[], side4[]};
Physical Volume("fluid")     = {3};

// Cell size grows with distance from the ball
Field[1] = Distance;
Field[1].SurfacesList = {ball[]};
Field[1].Sampling = 100;
Field[2] = Threshold;
Field[2].InField = 1;
Field[2].SizeMin = D/40;
Field[2].SizeMax = 2*D;
Field[2].DistMin = 0.2*D;
Field[2].DistMax = 8*D;

// Refined wake region behind the ball
Field[3] = Box;
Field[3].VIn = D/8;
Field[3].VOut = 2*D;
Field[3].XMin = 0;
Field[3].XMax = 10*D;
Field[3].YMin = -2*D;
Field[3].YMax = 2*D;
Field[3].ZMin = -2*D;
Field[3].ZMax = 2*D;
Field[3].Thickness = 2*D;

// Use whichever size is smaller
Field[4] = Min;
Field[4].FieldsList = {2, 3};
Background Field = 4;

Mesh.MeshSizeExtendFromBoundary = 0;