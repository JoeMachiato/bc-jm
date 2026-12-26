acc 0;

bump(v) {
    extrn acc;
    acc = acc + v;
    return(acc);
}

main() {
    extrn acc, bump;
    auto i, x, fp;

    ; /* standalone empty statement */
    if (0) ; else acc = acc + 10;
    if (1) ; /* empty then-branch */

    i = 5;
    while ((i = i - 1) > 0) ; /* empty loop body -> i = 0 */

    1 + 2 * 3;
    x = 4;
    x;
    1 ? bump(7) : bump(100); /* acc = 17 */
    0 ? bump(100) : bump(8); /* acc = 25 */

    fp = &bump;
    (*&fp)(15); /* acc = 40 */

    /* 40 + 0 + 4 = 44 */
    return(acc + i + x);
}