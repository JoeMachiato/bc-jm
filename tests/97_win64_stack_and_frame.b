rec0(n) {
    extrn rec0;
    if (n == 0) return(0);
    return(1 + rec0(n - 1));
}

rec1(n) {
    extrn rec1;
    auto t;
    if (n == 0) return(0);
    t = 1;
    return(t + rec1(n - 1));
}

chk4(a, b, c, d) {
    auto x, y;
    return(((&a & 15) == 0) & ((&y & 15) == 0) & (a + b + c + d == 10));
}

chk5(a, b, c, d, e) {
    auto t;
    t = e;
    return(((&a & 15) == 0) & (t == 5));
}

chk6(a, b, c, d, e, f) {
    return(((&a & 15) == 0) & (e + f == 11));
}

main() {
    extrn rec0, rec1, chk4, chk5, chk6, sprintf, char;
    auto r1, r2, r3, r4, fp4, fp5, fp6, buf[4];

    r1 = (rec0(4000) == 4000) * 30;
    r2 = (rec1(3000) == 3000) * 25;

    fp4 = &chk4;
    fp5 = &chk5;
    fp6 = &chk6;

    r3 = chk4(1, 2, 3, 4)
       + (0 + chk4(1, 2, 3, 4))
       + chk5(1, 2, 3, 4, 5)
       + (0 + chk5(1, 2, 3, 4, 5))
       + chk6(1, 2, 3, 4, 5, 6)
       + (0 + chk6(1, 2, 3, 4, 5, 6))
       + fp4(1, 2, 3, 4)
       + (0 + fp5(1, 2, 3, 4, 5))
       + (0 + fp6(1, 2, 3, 4, 5, 6))
       + (0 + chk5(1, 2, 3, 4, chk6(1, 2, 3, 4, 5, 6) + 4));
    r3 = r3 * 4;

    r4 = sprintf(buf, "%lld-%lld-%lld-%lld", 1, 2, 3, 4)
       + (0 + sprintf(buf, "%lld-%lld-%lld-%lld", 1, 2, 3, 4))
       + (char(buf, 6) == '4') * 8;

    return(r1 + r2 + r3 + r4);
}