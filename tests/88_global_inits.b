z;
neg -15;
oct 010;
ch 'A';
msg "hello";
target 17;
ptr target;
.dotval 6;
dotptr .dotval;
fp add2;

add2(a, b) {
    return(a + b);
}

seq 10, -3, 'C', "ok", add2;

main() {
    extrn z, neg, oct, ch, msg, target, ptr, .dotval, dotptr, fp, seq, b_char;
    auto p, r1, r2, r3, r4, r5, r6;

    r1 = (z == 0) ? 5 : 0;
    z = 4;
    r1 =+ z;

    r2 = (neg + 20) + oct + (ch - 60);

    r3 = (b_char(msg, 0) == 'h') * 4 + (b_char(msg, 4) == 'o') * 6 + (b_char(msg, 5) == 0) * 2;

    r4 = *ptr + *dotptr;
    *ptr = 19;
    r4 =+ (target == 19) * 3;

    r5 = (fp)(11, 13);

    p = &seq;
    r6 = p[0] + p[1] + (p[2] == 'C') * 5 + (b_char(p[3], 1) == 'k') * 7 + p[4](4, 5);
    /* 10 + (-3) + 5 + 7 + 9 = 28 */

    /* 9 + 18 + 12 + 26 + 24 + 28 = 117 */
    return(r1 + r2 + r3 + r4 + r5 + r6);
}