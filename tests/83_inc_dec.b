g 10;

main() {
    extrn g;
    auto a, b, v[3], p, n, k, sum, r1, r2, r3, r4, r5, r6, r7;

    a = 5;
    r1 = ++a;
    r1 = r1 + a++;
    r1 = r1 + --a;
    r1 = r1 + a--;
    r1 = r1 + a;

    r2 = g++ + ++g;
    g--;
    r2 = r2 + g;

    v[0] = 3;
    v[1] = 10;
    v[2] = 20;
    r3 = v[0]++ + ++v[1] + v[2]--;
    r3 = r3 + v[0] + v[1] + v[2];

    p = v;
    ++*p;
    (*p)++;
    r4 = v[0];

    p = &v[2];
    *p++ = 7;
    r5 = v[2] + (p - &v[2]);

    n = 4;
    sum = 0;
    while (n-- > 0) {
        sum = sum + n;
    }
    k = 0;
    while (++k < 4) {
        sum = sum + k;
    }

    b = 5;
    r6 = -b++ + b;
    (b)++;
    r7 = ++(b);

    /* 29 + 33 + 68 + 6 + 8 + 12 + 1 + 8 = 165 */
    return(r1 + r2 + r3 + r4 + r5 + sum + r6 + r7);
}