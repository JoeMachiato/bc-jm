buf[3];

get_buf() {
    extrn buf;
    return(buf);
}

add2(x, y) {
    return(x + y);
}

main() {
    extrn buf, get_buf, add2;
    auto a, b, c, n, sum, p, q, r1, r2, r3, r4, r5;

    a = b = c = 7;
    r1 = a + b + c; /* 21 */

    sum = 0;
    n = 5;
    while ((n = n - 1) >= 0) {
        sum = sum + n; /* 4 + 3 + 2 + 1 + 0 = 10 */
    }

    r2 = 0;
    if ((a = 4) == 4) { r2 = a; }
    if (b = 0) { r2 = r2 + 100; }

    r3 = add2(a = 3, b = 6) + a + b; /* 9 + 3 + 6 = 18 */

    p = buf;
    *p = 5;
    *(p + 8) = 12;
    get_buf()[2] = 15;
    r4 = buf[0] + buf[1] + buf[2];

    (c) = 8;
    q = &get_buf()[2];
    (*q) = 20;
    r5 = c + buf[2];

    /* 21 + 10 + 4 + 18 + 32 + 28 = 113 */
    return(r1 + sum + r2 + r3 + r4 + r5);
}
