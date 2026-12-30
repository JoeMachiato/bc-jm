e1[];
e2[];
g 10;
g2 7;
acc 0;
bonus 19;

sum_loop(n) {
    while (n > 0)
        extrn acc;
        acc =+ n--;
}

fn_lbl() {
    { auto unused; }
    goto hit;
    return(0);
hit:
    extrn bonus;
    return(bonus);
}

main() {
    extrn e1, e2, acc, sum_loop, fn_lbl;
    auto r1, r2;

    r1 = (e1[0] == 0) * 5 + (e2[0] == 0) * 6; /* 11 */
    e1[0] = 17;
    e2[0] = 23;
    r1 = r1 + e1[0] + e2[0]; /* 11 + 17 + 23 = 51 */

    if (0)
        extrn g;
        g = 99;

    if (1)
        auto t;
        t = 14;

    if (0)
        lbl_skip: extrn g2; g2 = 88;
    else
        g2 =+ 5;

    r2 = g + t + g2;

    sum_loop(5);

    /* 51 + 36 + 15 + 19 = 121 */
    return(r1 + r2 + acc + fn_lbl());
}