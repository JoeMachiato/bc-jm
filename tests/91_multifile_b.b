shared_acc 10;
table[] 4, 8, 12;
.dot_val 7;
msg "hello";

add_to_acc(n) {
    extrn shared_acc;
    shared_acc =+ n;
    return(shared_acc);
}

.dot_sum(x, y) {
    extrn .dot_val;
    auto s;
    s = x + y + .dot_val;
    if (s < 0) goto neg;
    return(s);
neg:
    return(0);
}

get_msg_ch(i) {
    extrn msg, b_char;
    return(b_char(msg, i));
}