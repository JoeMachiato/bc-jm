sym_names[128];
sym_vals[16];
sym_count 0;

sym_copy(dst, src) {
    extrn b_char, b_lchar;
    auto i, c;
    i = 0;
    c = b_char(src, 0);
    while (c != 0) {
        b_lchar(dst, i, c);
        i = i + 1;
        c = b_char(src, i);
    }
    b_lchar(dst, i, 0);
}

sym_find(name) {
    extrn sym_names, sym_count, strcmp;
    auto i;
    i = 0;
    while (i < sym_count) {
        if (strcmp(sym_names + i * 64, name) == 0) {
            return(i);
        }
        i = i + 1;
    }
    return(-1);
}

sym_add(name, val) {
    extrn sym_names, sym_vals, sym_count;
    auto idx;
    if (sym_find(name) != -1) return(-1);
    if (sym_count >= 16) return(-2);
    sym_copy(sym_names + sym_count * 64, name);
    sym_vals[sym_count] = val;
    idx = sym_count;
    sym_count = sym_count + 1;
    return(idx);
}

sym_set(name, val) {
    extrn sym_vals;
    auto idx;
    idx = sym_find(name);
    if (idx == -1) return(-1);
    sym_vals[idx] = val;
    return(idx);
}

main() {
    extrn sym_vals, sym_count, malloc, free, b_lchar;
    auto dyn, sum;

    if (sym_add("alpha", 10) != 0) return(1);
    if (sym_add("beta", 20) != 1) return(2);
    if (sym_add("gamma", 30) != 2) return(3);
    if (sym_add("delta", 40) != 3) return(4);

    if (sym_add("beta", 99) != -1) return(5);
    if (sym_count != 4) return(6);
    if (sym_find("missing") != -1) return(7);

    sym_set("gamma", 35);
    dyn = malloc(16);
    b_lchar(dyn, 0, 'd');
    b_lchar(dyn, 1, 'e');
    b_lchar(dyn, 2, 'l');
    b_lchar(dyn, 3, 't');
    b_lchar(dyn, 4, 'a');
    b_lchar(dyn, 5, 0);

    sum = sym_vals[sym_find("alpha")] + sym_vals[sym_find("beta")];
    sum = sum + sym_vals[sym_find("gamma")] + sym_vals[sym_find(dyn)];
    free(dyn);

    return(sum);
}
