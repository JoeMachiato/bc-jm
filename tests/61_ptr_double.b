main() {
    auto x, p, pp, v;
    x = 7;
    p = &x;
    pp = &p;
    v = **pp;
    **pp = 20;
    return(v + x + **pp + *(&x));
}
