src 0;
pos 0;
cur_tok 0;
cur_val 0;

next_tok() {
    extrn src, pos, cur_tok, cur_val, b_char;
    auto c, val;

    while (b_char(src, pos) == ' ') {
        pos = pos + 1;
    }
    c = b_char(src, pos);
    if (c == 0) {
        cur_tok = 0;
        return;
    }
    if (c >= '0' & c <= '9') {
        val = 0;
        while (c >= '0' & c <= '9') {
            val = val * 10 + (c - '0');
            pos = pos + 1;
            c = b_char(src, pos);
        }
        cur_val = val;
        cur_tok = 1;
        return;
    }
    cur_tok = c;
    pos = pos + 1;
}

eval_factor() {
    extrn cur_tok, cur_val;
    auto v;

    if (cur_tok == 1) {
        v = cur_val;
        next_tok();
        return(v);
    }
    if (cur_tok == '-') {
        next_tok();
        return(-eval_factor());
    }
    if (cur_tok == '(') {
        next_tok();
        v = eval_expr();
        if (cur_tok != ')') return(-999);
        next_tok();
        return(v);
    }
    return(-999);
}

eval_term() {
    extrn cur_tok;
    auto left, right, op;

    left = eval_factor();
        while (cur_tok == '**' | cur_tok == '/' | cur_tok == '%') {
        op = cur_tok;
        next_tok();
        right = eval_factor();
        if (op == '**') left = left * right;
        else if (op == '/') left = left / right;
        else left = left % right;
    }
    return(left);
}

eval_expr() {
    extrn cur_tok;
    auto left, right, op;

    left = eval_term();
    while (cur_tok == '+' | cur_tok == '-') {
        op = cur_tok;
        next_tok();
        right = eval_term();
        if (op == '+') left = left + right;
        else left = left - right;
    }
    return(left);
}

eval_str(s) {
    extrn src, pos, cur_tok;
    auto res;
    src = s;
    pos = 0;
    next_tok();
    res = eval_expr();
    if (cur_tok != 0) return(-999);
    return(res);
}

main() {
    auto r1, r2;
    r1 = eval_str(" 12 + 3 ** (4 + 5) - (100 / 5) + -2 ** -7 ");
    r2 = eval_str("((8 + 2) ** (9 - 4) + 15) / 5 + 17 % 5");
    return(r1 * 2 + r2);
}
