main() {
    extrn shared_acc, table, .dot_val, msg;
    extrn add_to_acc, .dot_sum, get_msg_ch, b_char, b_lchar;
    auto r1, r2, r3, r4, r5, buf[2];

    r1 = add_to_acc(5); /* shared_acc = 15, r1 = 15 */
    shared_acc =+ 3; /* shared_acc = 18 */

    r2 = table[0] + table[1] + table[2]; /* 4 + 8 + 12 = 24 */

    .dot_val =+ 2; /* .dot_val = 9 */
    r3 = .dot_sum(6, 5); /* 6 + 5 + 9 = 20 */

    /* 4. RUNTIME b_char / b_lchar USED IN BOTH UNITS */
    b_lchar(buf, 0, get_msg_ch(0)); /* 'h' */
    b_lchar(buf, 1, b_char(msg, 4)); /* 'o' */
    r4 = (b_char(buf, 0) == 'h') * 7 + (b_char(buf, 1) == 'o') * 8; /* 15 */

    r5 = 0;
    goto ok;
    r5 = 99;
ok:
    r5 = 11;

    /* 15 + 18 + 24 + 20 + 15 + 11 = 103 */
    return(r1 + shared_acc + r2 + r3 + r4 + r5);
}