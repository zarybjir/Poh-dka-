// Povrch modelů bez textur: barva vrcholu, UV2 = drsnost a kovovost, UV2.x nad 1,5 je světlo.
vec3 lamp_kind(float k) { return k < 2.5 ? vec3(1.0, 0.95, 0.86) * 9.0 : (k < 3.5 ? vec3(1.0, 0.05, 0.02) * 4.0 : (k < 4.5 ? vec3(1.0, 0.72, 0.42) * 3.0 : (k < 5.5 ? vec3(1.0, 0.04, 0.02) * 9.0 : vec3(0.1, 1.0, 0.5) * 4.0))); }
