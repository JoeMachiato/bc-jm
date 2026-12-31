g_lbl 0;

dispatch(idx) {
    auto tab[4];
    tab[0] = l0;
    tab[1] = l1;
    tab[2] = l2;
    tab[3] = l3;
    goto tab[idx];
l0: return(5);
l1: return(11);
l2: return(17);
l3: return(23);
}

pick(c) {
    goto c ? yes : no;
yes: return(14);
no:  return(6);
}

main() {
    extrn g_lbl, dispatch, pick;
    auto r1, r2, r3, r4, p, eq_ok;

    r1 = dispatch(0) + dispatch(1) + dispatch(2) + dispatch(3);
    r2 = 0;
    p = s1;
again:
    goto p;
s1:
    r2 =+ 7;
    p = s2;
    goto again;
s2:
    r2 =+ 13;
    p = s3;
    goto again;
s3:
    r2 =+ 9;

    r3 = pick(1) + pick(0);

    g_lbl = after;
    eq_ok = (g_lbl == after) * 4 + (l_a != l_b) * 5;
    goto g_lbl;
l_a:
    return(0);
l_b:
    return(0);
after:
    r4 = eq_ok + 8;

    /* 122 */
    return(r1 + r2 + r3 + r4);
}