v0[3];
v1[4] 10, 20, -5, 'A';
v2[] "hi", "ok", "B";
v3[5] 7, 8;
v4[2] 3, 4, 5, 6;
ops[] inc1, dbl;
.dvec[3] 2;

inc1(x) {
    return(x + 1);
}

dbl(x) {
    return(x * 2);
}

main() {
    extrn v0, v1, v2, v3, v4, ops, .dvec, b_char;
    auto z_ok, r1, r2, r3, r4, r5, r6;

    r1 = v1[0] + v1[1] + v1[2] + (v1[3] - 60);

    r2 = (b_char(v2[0], 0) == 'h') * 4
       + (b_char(v2[1], 1) == 'k') * 5
       + (b_char(v2[2], 0) == 'B') * 6;

    z_ok = (v3[2] == 0) & (v3[3] == 0) & (v3[4] == 0);
    v3[4] = 9;
    r3 = v3[0] + v3[1] + v3[4] + z_ok * 3;

    r4 = v4[0] + v4[1] + v4[2] + v4[3];

    .dvec[2] = 5;
    r5 = ops[0](10) + ops[1](6) + .dvec[0] + .dvec[2];

    v0[1] = 4;
    r6 = v0[1] + ((v0[0] == 0) & (v0[2] == 0)) * 2;

    return(r1 + r2 + r3 + r4 + r5 + r6);
}