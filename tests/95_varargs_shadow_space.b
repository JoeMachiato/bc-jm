sum_from_x1(n, x1) {
    auto p, i, s;
    p = &x1;
    i = 0;
    s = 0;
    while (i < n) {
        s =+ p[i];
        i++;
    }
    return(s);
}

sum_after_first(n) {
    auto p, i, s;
    p = &n;
    i = 1;
    s = 0;
    while (i <= n) {
        s =+ p[i];
        i++;
    }
    return(s);
}

mutate_and_check(a, b, c, d, e, f, g) {
    auto p;
    a =+ 1;
    d =+ 2;
    e =+ 3;
    g =+ 4;
    p = &a;
    return(p[0] + p[1] + p[2] + p[3] + p[4] + p[5] + p[6]);
}

dbl(v) return(v * 2);

/* MINI FORMATTER WITH NESTED CALLS THAT CLOBBER %rcx/%rdx/%r8/%r9 */
weighted_varargs(fmt, x1) {
    extrn char, dbl;
    auto p, i, c, s;
    p = &x1;
    i = 0;
    s = 0;
    while ((c = char(fmt, i)) != 0) {
        if (c == 'd') s =+ dbl(p[i]);
        else s =+ p[i];
        i++;
    }
    return(s);
}

main() {
    extrn sum_from_x1, sum_after_first, mutate_and_check, weighted_varargs;
    auto r1, r2, r3, r4;

    r1 = sum_from_x1(3, 2, 4, 6) + sum_from_x1(6, 1, 2, 3, 4, 5, 6);

    r2 = sum_after_first(5, 3, 5, 7, 9, 11);

    r3 = mutate_and_check(1, 2, 3, 4, 5, 6, 7);

    r4 = weighted_varargs("adada", 1, 2, 3, 4, 5);

    return(r1 + r2 + r3 + r4);
}