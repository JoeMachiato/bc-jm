main() {
    auto a, b, c, d, e, f, g, h, n, s;

    a = 1 << 4; /* 16 */
    b = 64 >> 2; /* 16 */
    c = 1 << 2 + 1; /* 1 << 3 = 8 ('+' tighter than '<<') */
    d = 32 >> 4 - 2; /* 32 >> 2 = 8 ('-' tighter than '>>') */
    e = 64 >> 2 >> 1; /* (64 >> 2) >> 1 = 8 (left-to-right) */
    f = (1 << 3 == 8) + (16 >> 2 < 5); /* 1 + 1 = 2 (shift tighter than cmp) */
    n = 3;
    g = 5 << n; /* 40 (variable shift count in %cl) */
    h = (7 << 0) + (7 >> 0); /* 14 (shift by 0) */
    s = (-16 >> 2) == -4; /* 1 (arithmetic shift sarq; 0 if shrq) */

    /* 16 + 16 + 8 + 8 + 8 + 2 + 40 + 14 + 1 = 113 */
    return(a + b + c + d + e + f + g + h + s);
}