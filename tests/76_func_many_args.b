sum6(a, b, c, d, e, f) {
    return(a + b * 2 + c * 3 + d * 4 + e * 5 + f * 6);
}

sub5(a, b, c, d, e) {
    return(e - d + c - b + a);
}

weighted8(a, b, c, d, e, f, g, h) {
    return(h - g + f - e + d - c + b - a);
}

main() {
    extrn sum6, sub5, weighted8, sprintf, strlen, b_char;
    auto buf[8], r1, r2, r3, r4;

    r1 = sum6(1, 2, 3, 4, 5, 6);
    r2 = 10 + sub5(1, 2, 3, 4, 5);
    r3 = weighted8(1, 2, 3, 4, 5, 6, 7, sub5(2, 3, 4, 5, 10));

    sprintf(buf, "%d,%d,%d,%d,%d", 1, 2, 3, 4, 5);
    r4 = strlen(buf) + (b_char(buf, 8) == '5');

    return(r1 + r2 + r3 + r4);
}
