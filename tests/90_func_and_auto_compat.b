g 10;

sq(x) return(x * x);

abs(x)
    if (x < 0) return(-x);
    else return(x);
bump_g(d) extrn g; g =+ d;

noop() ;
 
sw_fn(x)
    switch x {
        case 1: return(7);
        case 2: return(13);
        default: return(3);
    }

main() {
    extrn g, sq, abs, bump_g, noop, sw_fn;
    auto a, v 3, b[2], z 0, sum, r1, r2, r3, r4;

    noop();
    bump_g(5);

    r1 = sq(4) + abs(-6) + abs(3);
    r2 = sw_fn(1) + sw_fn(2) + sw_fn(9) + g;

    a = 11;
    v[0] = 2;
    v[1] = 4;
    v[2] = 6;
    v[3] = 8;
    b[0] = 5;
    b[1] = 9;
    z[0] = 12;

    sum = v[0] + v[1] + v[2] + v[3];
    r3 = a + b[0] + b[1] + z[0];
    r4 = *(v + 24);

    /* 128 */
    return(r1 + r2 + sum + r3 + r4);
}