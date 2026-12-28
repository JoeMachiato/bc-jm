main() {
    extrn char, lchar, b_char, b_lchar;
    auto s, buf[1], r1, r2, r3, r4;

    /* 1. *e, *(, *) IN CHAR CONSTANTS */
    r1 = ('*e' == 4) * 10 + ('*(' == 123) * 11 + ('*)' == 125) * 12;

    s = "*e*(*)*t*n***'*"";
    r2 = (char(s, 0) == 4) * 3
       + (char(s, 1) == 123) * 4
       + (char(s, 2) == 125) * 5
       + (char(s, 3) == 9) * 6
       + (char(s, 4) == 10) * 7
       + (char(s, 5) == 42) * 8
       + (char(s, 6) == 39) * 9
       + (char(s, 7) == 34) * 10
       + (char(s, 8) == 0) * 2;

    r4 = lchar(buf, 0, '*(') - 120;
    r4 = r4 + b_lchar(buf, 1, '*)') - 120;
    r4 = r4 + lchar(buf, 2, '*e');
    r3 = (b_char(buf, 0) == 123) * 7
       + (char(buf, 1) == 125) * 8
       + (char(buf, 2) == 4) * 9;

    /* 33 + 54 + 24 + 12 = 123 */
    return(r1 + r2 + r3 + r4);
}