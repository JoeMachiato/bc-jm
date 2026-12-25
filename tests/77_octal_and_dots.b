val.a 010;      /* 8 */
val.b 077;      /* 63 */
.L0 010;        /* 8 - tests collision with internal .L0 label */
. 05;           /* 5 - tests bare '.' (GAS location counter) */
.v[2];          /* global vector starting with '.' */

.add(x.1, y.2) {
    return(x.1 + y.2);
}

main() {
    extrn val.a, val.b, .L0, ., .v, .add;
    auto a.b, c, p, q;

    a.b = 0100; /* 64 */
    c = 0;      /* 0 */

    . = . + 1;  /* 6 */
    .v[0] = 04; /* 4 */
    .v[1] = 06; /* 6 */

    p = &.L0;   /* *p = 8 */
    q = &.v[1]; /* *q = 6 */

    /* 71 + 64 - 10 + 0 + 6 + 4 + 8 + 6 = 149 */
    return(.add(val.a, val.b) + a.b - 012 + c + . + .v[0] + *p + *q);
}
