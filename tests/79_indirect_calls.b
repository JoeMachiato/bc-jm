add(a, b) {
    return(a + b);
}

sub(a, b) {
    return(a - b);
}

sum6(a, b, c, d, e, f) {
    return(a + b + c + d + e + f);
}

pick(k) {
    extrn add, sub;
    if (k == 0) { return(&add); }
    return(&sub);
}

apply(fn, x, y) {
    return(fn(x, y));
}

acc 0;
gfp 0;

bump(n) {
    extrn acc;
    acc = acc + n;
}

main() {
    extrn add, sub, sum6, pick, apply, acc, gfp, bump;
    auto fn, ops[2], pp, r1, r2, r3, r4, r5, r6, r7;

    fn = &add;
    r1 = fn(10, 5);

    r2 = apply(&sub, 20, 7);

    ops[0] = &add;
    ops[1] = &sub;
    r3 = ops[0](3, 4) + ops[1](10, 2);

    r4 = pick(0)(6, 7) + pick(1)(10, 4);

    fn = &sum6;
    r5 = 1 + fn(1, 2, 3, 4, 5, 6);

    pp = &fn;
    r6 = (*pp)(1, 1, 1, 1, 1, 1);

    gfp = &add;
    r7 = (gfp)(4, 5);

    fn = &bump;
    fn(5);
    ops[0] = &bump;
    ops[0](7);
    gfp = &bump;
    (gfp)(3);

    /* 15 + 13 + 15 + 19 + 22 + 6 + 9 + 15 = 114 */
    return(r1 + r2 + r3 + r4 + r5 + r6 + r7 + acc);
}